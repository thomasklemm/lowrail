#!/usr/bin/env bash
# mutants.sh P1_TREE P2_TREE PROBE_BASE P3_TREE TEXTS_BASE: plausible wrong versions of the candidates, against i18n's suite
# and probe.rb (P1, P2) or probe_texts.rb (P3). The last two arguments alone are enough with ONLY=P3.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
bin=$HOME/.local/share/mise/installs/ruby/4.1.0/bin
try() {
  local tree=$1 label=$2 file=$3 from=$4 to=$5 tmp
  tmp=$(mktemp -d); cp -r "$tree/." "$tmp"; rm -rf "$tmp/.git"
  FROM=$from TO=$to python3 -I -c 'import os,sys; p=sys.argv[1]; s=open(p).read(); a=os.environ["FROM"]; assert s.count(a)==1, s.count(a); open(p,"w").write(s.replace(a,os.environ["TO"]))' "$tmp/$file" || { echo "$label: no match"; return; }
  (cd "$tmp" && git init -q . && git add -A && env -i HOME="$tmp" LANG=C.UTF-8 PATH="$bin:/usr/bin:/bin" BUNDLE_GEMFILE="$tmp/Gemfile" bundle exec rake test 2>&1 | grep -E '^[0-9]+ runs' | sed "s/^/$label: suite /")
  env -i HOME="$tmp" LANG=C.UTF-8 PATH="$bin:/usr/bin:/bin" I18N_LIB="$tmp/lib" ruby -W0 "$here/$probe" 2>/dev/null > "$tmp/probe.txt"
  echo "$label: $probe $(diff -a "$PROBE_BASE" "$tmp/probe.txt" | grep -ac '^>') differ"
  rm -rf "$tmp"
}
PROBE_BASE=$3 probe=probe.rb
I=lib/i18n/interpolate/ruby.rb F=lib/i18n/backend/fallbacks.rb
if [ "${ONLY:-}" != P3 ]; then
try "$1" "P1 always the default" $I 'patterns == DEFAULT_INTERPOLATION_PATTERNS ? DEFAULT_PATTERN : INTERPOLATION_PATTERNS_CACHE[patterns]' 'DEFAULT_PATTERN'
try "$1" "P1 compares sizes only" $I 'patterns == DEFAULT_INTERPOLATION_PATTERNS ?' 'patterns.size == 3 ?'
try "$1" "P1 memoized pattern" $I 'pattern = patterns ==' 'pattern = @pattern ||= patterns =='
try "$2" "P2 keeps the flag" $F '        options.delete(:fallback_in_progress) if options.key?(:fallback_in_progress)
' ''
try "$2" "P2 flag removed after the return" $F '        options.delete(:fallback_in_progress) if options.key?(:fallback_in_progress)
        return subject unless subject.is_a?(Symbol) || subject.is_a?(Proc)
' '        return subject unless subject.is_a?(Symbol) || subject.is_a?(Proc)
        options.delete(:fallback_in_progress) if options.key?(:fallback_in_progress)
'
try "$2" "P2 forgets procs" $F 'unless subject.is_a?(Symbol) || subject.is_a?(Proc)' 'unless subject.is_a?(Symbol)'
fi
[ $# -ge 5 ] || exit 0
PROBE_BASE=$5 probe=probe_texts.rb
echo "P3 itself: $probe $(env -i LANG=C.UTF-8 PATH="$bin:/usr/bin:/bin" I18N_LIB="$4/lib" ruby -W0 "$here/$probe" | diff -a "$PROBE_BASE" - | grep -ac '^>') differ"
try "$4" "P3 splits the empty text" $I '!string.empty? && ' ''
try "$4" "P3 splits %% and %<x>" $I '!string.match?(/%[%<]/) && ' ''
try "$4" "P3 text before the value" $I '        value = interpolation_value(key, string, values)
        value = "#{value}" unless value.is_a?(String)
        filled << parts[index] << value' '        filled << parts[index]
        value = interpolation_value(key, string, values)
        value = "#{value}" unless value.is_a?(String)
        filled << value'
try "$4" "P3 appends Integers as characters" $I '        value = "#{value}" unless value.is_a?(String)
' ''
try "$4" "P3 starts in UTF-8" $I 'string.byteslice(0, 0)' "+''"
try "$4" "P3 treats nil as missing" $I 'values.key?(key)' '!values[key].nil?'
try "$4" "P3 keeps the last empty part out" $I 'DEFAULT_INTERPOLATION_PATTERNS[1], -1)' 'DEFAULT_INTERPOLATION_PATTERNS[1])'
