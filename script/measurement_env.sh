# Bash cannot see or unset inherited names such as dotted keys.
remove=$(python3 -I - "$root/script/measurement-env" <<'PY'
import os, re, sys
allowed = set(open(sys.argv[1]).read().split()) - set(re.findall(r'\w+', os.getenv('AMP_SECRET_ENV_NAMES', '')))
for name in os.environ.keys() - allowed:
    if not re.fullmatch('[a-zA-Z_][a-zA-Z_0-9]*', name):
        sys.exit('Unsupported environment name')
    print(name)
PY
) || exit 1
for variable in $remove; do unset -v "$variable" || exit 1; done
