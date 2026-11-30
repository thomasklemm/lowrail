#include <ruby.h>
#include <valgrind/callgrind.h>

/* One Callgrind dump per call: the dump holds the cost since the previous one,
 * so phases.rb attributes each interval to the phase that ran in it. */
static VALUE dump(VALUE self) {
    CALLGRIND_DUMP_STATS;
    return Qnil;
}

void Init_bootcg(void) {
    VALUE module = rb_define_module("BootCallgrind");
    rb_define_singleton_method(module, "dump", dump, 0);
}
