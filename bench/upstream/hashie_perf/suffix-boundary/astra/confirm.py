import hashlib
import pathlib
import subprocess

source = pathlib.Path('.amp/in/orb-backup/astra-hm6/source')
evidence = pathlib.Path('bench/upstream/hashie_perf/suffix-boundary/astra')

def git(*args):
    return subprocess.check_output(['git', '-C', str(source), *args]).decode()

pairs = [
    ('hm6', '83aa1ae250fe022160782753197f053b39a7139f', '23d9a8e7cfc025bbaa2c70e5bacb4000770bf144', 674),
    ('hm6-675', '5717557285aa409d9eb13ac754cfbf3815a3fb37', '9901e3b9a9d103a227283757626804308de66a53', 675),
    ('hm6-676', 'ddfe16df1a3d569c35ec2073de37195f182472e3', '27c267292cf36e1ae409e872b264ac4ab1de0d0f', 676),
]
old_comment = '''    # Each allowed suffix by its byte. The last byte of an ASCII name is
    # its suffix. Other names need `end_with?`, as a character of two bytes
    # can end in the byte of `_` in Shift_JIS, Big5 and GBK.'''
new_comment = '    # A character longer than one byte can end in the byte of `_` without being a suffix.'
for branch, old, new, number in pairs:
    assert git('rev-parse', branch).strip() == new
    assert git('rev-parse', new + '^').strip() == '32fdb4f25f98ec1645ff33bec5058093bba2008b'
    for field in ('%P', '%an <%ae>', '%aI', '%B'):
        assert git('show', '-s', '--format=' + field, old) == git('show', '-s', '--format=' + field, new)
    assert git('diff', '--name-only', old, new).splitlines() == ['lib/hashie/mash.rb']
    old_source = git('show', old + ':lib/hashie/mash.rb')
    assert old_source.count(old_comment) == 1
    assert old_source.replace(old_comment, new_comment) == git('show', new + ':lib/hashie/mash.rb')
    (evidence / f'confirmation-{number}.patch').write_text(git('diff', old, new))
    git('diff', '--check', old, new)
    print(new, number, 'only the exact comment changed; parent/message/author/date preserved')

previous = (evidence / 'reviewed-title-body.md').read_text()
current = pathlib.Path('bench/upstream/pr-queue/items/HM6.md').read_text().split('---', 2)[2]
replacement = "The check has a small cost. In Duel on Ruby 4.0 against master, `respond_to?` measured 3 to 6% more CPU under the interpreter and YJIT, and the three other suffix-call benchmarks 1 to 4%. These benchmarks were faster than before #671 in the earlier comparison. Under ZJIT `respond_to?` measured 4 to 8% more, versus 1 to 4% on identical code. The ZJIT job failed in two of three attempts."
assert current == previous.rsplit('\n\n', 1)[0] + '\n\n' + replacement + '\n'
(evidence / 'confirmed-title-body.md').write_text(current)
print('Title/body differs only by the exact approved paragraph')
print('Title/body SHA-256:', hashlib.sha256(current.encode()).hexdigest())
