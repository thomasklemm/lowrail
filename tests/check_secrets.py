import base64
import gzip
import io
import json
import lzma
import os
from pathlib import Path
import subprocess
import tarfile
import tempfile
import zipfile

scripts = Path(__file__).resolve().parents[1] / 'script'
token = 'ghp_' + '0' * 36
secret = 'invented"dummy\\value\nonly&more'
env = dict(PATH=os.environ['PATH'], DUMMY_SECRET=secret, GIT_AUTHOR_NAME='Thomas Klemm',
           GIT_COMMITTER_NAME='Thomas Klemm', GIT_AUTHOR_EMAIL='github@tklemm.eu', GIT_COMMITTER_EMAIL='github@tklemm.eu')


def run(*args, reject=False):
    result = subprocess.run(args, env=env, capture_output=True)
    if reject:
        assert result.returncode and b'check-secrets:' in result.stderr, args[0]
        assert all(s not in result.stderr + result.stdout for s in (token.encode(), secret.encode(), file.read_bytes()))
    else:
        assert not result.returncode, args[0]


with tempfile.TemporaryDirectory() as tmp:
    os.chdir(tmp)
    run('git', 'init', '-b', 'main')
    run('git', 'init', '--bare', 'remote')
    run('git', 'config', 'core.hooksPath', scripts / 'hooks')
    for who in ['GIT_AUTHOR_IDENT', 'GIT_COMMITTER_IDENT']:
        assert subprocess.check_output(['git', 'var', who], env=env).startswith(b'Thomas Klemm <github@tklemm.eu> ')
    file = Path('receipt')
    file.write_text('background-task-processing-for-examples')
    run('git', 'add', file)
    run(scripts / 'commit', '-m', 'clean')
    run('git', 'push', 'remote', 'HEAD:main')

    packed = io.BytesIO()
    with zipfile.ZipFile(packed, 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('inner', gzip.compress(json.dumps({token: 1}).encode()))
    with tarfile.open(file, 'w:xz') as tar:
        entry = tarfile.TarInfo('renamed')
        entry.size = packed.tell()
        packed.seek(0)
        tar.addfile(entry, packed)
    nested = subprocess.check_output(['zstd', '-qc', file], env=env)
    with tarfile.open(file, 'w') as tar:
        for name, payload in [('hidden', gzip.compress(token.encode())), ('last.zip', b'PK\x05\x06' + bytes(18))]:
            entry = tarfile.TarInfo(name)
            entry.size = len(payload)
            tar.addfile(entry, io.BytesIO(payload))
    for data in [file.read_bytes(), nested, lzma.compress(b'clean')[:-5], token.encode(), json.dumps({token: 2}).encode(),
                 secret.encode(), json.dumps(secret).encode(), base64.b64encode(secret.encode()),
                 repr(secret).encode(), json.dumps(secret).replace('&', r'\u0026').encode(),
                 base64.b64encode(b'prefix:' + secret.encode() + b';suffix'),
                 b'-----BEGIN ' + b'RSA PRIVATE KEY-----', b'eyJabc.' + b'eyJdef.signature']:
        file.write_bytes(data)
        run('git', 'add', file)
        run(scripts / 'commit', '-m', 'unsafe', reject=True)
    run('git', 'commit', '-m', 'ordinary')
    file.write_text('removed')
    run('git', 'commit', '-am', 'remove')
    run('git', 'push', 'remote', 'HEAD:main', reject=True)
    fixture = Path('tests/fixtures/zero-token')
    fixture.parent.mkdir(parents=True)
    fixture.write_text(token + '\n')
    run(scripts / 'check-secrets', fixture)
    fixture.write_text(token + '1\n')
    run(scripts / 'check-secrets', fixture, reject=True)
