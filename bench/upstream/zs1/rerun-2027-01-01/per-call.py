"""python3 -I per-call.py CG_DIR: instructions per call of ../per_call.rb from cg-queue.sh, the empty loop subtracted."""
import re,sys
def total(a,c,n): return int(re.search(r'^(?:totals|summary): (\d+)',open(f'{sys.argv[1]}/per_call/{a}-{c}-{n}.cg').read(),re.M)[1])
def per(a,c): return (total(a,c,120000)-total(a,c,20000))/1e5
for c in 'iseq_symbol iseq_literal map_symbol map_literal sum_symbol sum_literal'.split():
    m,a,h=[per(x,c)-per(x,'empty') for x in('master','aa','head')]
    print(f'{c:13} master {m:7.1f}  aa {a:7.1f}  head {h:7.1f}  {h-m:+7.1f} ({(h/m-1)*100:+.1f}%)')
