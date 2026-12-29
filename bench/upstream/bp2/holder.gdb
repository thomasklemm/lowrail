set pagination off
set confirm off
set debuginfod enabled off
handle SIGVTALRM SIGPROF nostop noprint pass
set breakpoint pending on
break rand_mt_init
python
import gdb
class Holder(gdb.Command):
    def __init__(self): super().__init__("holder", gdb.COMMAND_USER)
    def invoke(self, a, t):
        f = gdb.newest_frame(); frames = []; cme = None; g = f
        while g:
            frames.append((int(g.read_register("rsp")), g.name())); 
            if g.name() == "vm_call_iseq_setup" and cme is None:
                g.select(); cme = int(gdb.parse_and_eval("(long)calling->cc->cme_")); cc = int(gdb.parse_and_eval("(long)calling->cc"))
            g = g.older()
        f.select()
        lo = frames[0][0]; hi = frames[-1][0] + 256
        mem = gdb.selected_inferior().read_memory(lo, hi - lo).tobytes()
        for label, v in (("cme", cme), ("cc", cc)):
            n = 0
            for off in range(0, len(mem) - 7, 8):
                if int.from_bytes(mem[off:off+8], "little") == v:
                    a = lo + off; own = [nm for sp, nm in frames if sp <= a]
                    print("HOLD machine stack", label, hex(a), "in frame", own[-1]); n += 1
            print("HOLD", label, "machine stack hits", n)
        # VM stack
        ec = gdb.parse_and_eval("ruby_current_ec") 
        base = int(ec["vm_stack"]); size = int(ec["vm_stack_size"]) * 8
        mem = gdb.selected_inferior().read_memory(base, size).tobytes()
        hits = [hex(base + o) for o in range(0, len(mem) - 7, 8) if int.from_bytes(mem[o:o+8], "little") == cme]
        print("HOLD vm stack cme hits", hits[:6], "cfp", ec["cfp"], "size", hex(size), "base", hex(base))
Holder()
end
run
holder
kill
quit
