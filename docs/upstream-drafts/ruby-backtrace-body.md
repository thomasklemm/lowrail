Since `location_format` switched to `"%"PRIsVALUE`, every backtrace line goes through `ruby__sfvextra`, which converts, encoding-checks and `StringValueCStr`s the file and method name. That made `Kernel#caller` and `Exception#backtrace` slower than in 4.0.

This checks encoding compatibility directly, formats the line number into a stack buffer, preallocates the output string from the input lengths, and appends both strings by length instead, so it still doesn't depend on NUL termination. The strings are unchanged where formatting already succeeds.

Under Callgrind on a 50-frame stack (fixed heap, repeated master runs within 0.03%), `caller` drops from 362k to 253k instructions per call (−30.2%) on short paths and from 402k to 260k (−35.3%) on 140-byte paths; `Exception#backtrace` drops from 374k to 262k (−29.8%) and from 414k to 269k (−34.9%).

`benchmark/vm_backtrace_to_s.yml` (10 repeats on a pinned core; `master-aa` is a second build of master). One of ten runs, which range from 1.27x to 1.40x:

```
master-aa: ruby 4.1.0dev (2026-12-20T20:43:59Z HEAD 7bc5bc38c7) +PRISM [x86_64-linux]
branch: ruby 4.1.0dev (2026-12-21T05:17:17Z HEAD b89d6f7828) +PRISM [x86_64-linux]
master: ruby 4.1.0dev (2026-12-20T20:43:59Z HEAD 7bc5bc38c7) +PRISM [x86_64-linux]
# Iteration per second (i/s)

|                   |master-aa|  branch|  master|
|:------------------|--------:|-------:|-------:|
|vm_backtrace_to_s  |  37.425k| 50.101k| 37.323k|
|                   |    1.00x|   1.34x|       -|
```
