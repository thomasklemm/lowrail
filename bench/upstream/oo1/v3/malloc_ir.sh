#!/usr/bin/env bash
# Self Ir of a Callgrind dump inside glibc's malloc.c (malloc, free, realloc and their internals).
"$HOME/w/valgrind-brk512/bin/callgrind_annotate" --inclusive=no --threshold=100 --auto=no "$1" 2>/dev/null |
  awk '/malloc\/malloc\.c:/ { n = $1; gsub(",", "", n); s += n } END { print s + 0 }'
