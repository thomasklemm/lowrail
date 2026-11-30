#!/bin/bash
# gdb-sites.sh RUBY_PREFIX PARSER : C call stack at the first rb_raise of "... contains null byte/char" per case (none = no raise)
R=$1; P=$2
run() { # name ruby-code
  echo "=== $1 ($P)"
  gdb -q -batch -nx \
    -ex 'set pagination off' -ex 'set print frame-arguments none' \
    -ex 'break rb_raise if (int)strstr(fmt, "contains null") != 0' \
    -ex run -ex 'bt 13' \
    --args $R/bin/ruby --disable-gems --parser=$P -e "$2" 2>&1 \
    | grep -E '^#[0-9]+ ' | sed -E 's/ \(\.\.\.\)//; s/0x[0-9a-f]+ in //' | head -13
}
run "Kernel#eval file name"            'begin; eval("caller(0,1)", nil, "a\0b.rb"); rescue ArgumentError; end'
run "Exception#backtrace"              'begin; eval("raise %q(x)", nil, "a\0b.rb"); rescue => e; e.backtrace rescue nil; end'
run "ISeq.compile file"                'RubyVM::InstructionSequence.compile("1", "a\0b.rb") rescue nil'
run "load NUL path"                    'load("/tmp/a\0b.rb") rescue nil'
run "require NUL path"                 'require("/tmp/a\0b.rb") rescue nil'
