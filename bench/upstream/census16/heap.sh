# Ruby 4.1.0 ignores RUBY_GC_HEAP_n_INIT_SLOTS (census14/heap.sh); this floor keeps GC out of the measured windows.
export RUBY_GC_HEAP_INIT_BYTES=67108864
export VALGRIND_PREFIX=/opt/c8-valgrind
