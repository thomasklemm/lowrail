# encoding: ascii-8bit
p(/a(?#ą)b/.encoding)
p(/a # ą
b/x.encoding)
p(/aąb/.encoding)
