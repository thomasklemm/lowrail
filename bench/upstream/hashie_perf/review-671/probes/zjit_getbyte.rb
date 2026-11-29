# frozen_string_literal: true

# Does String#getbyte(-1) leave ZJIT's code? ruby --zjit --zjit-stats zjit_getbyte.rb [last|negative] 2>&1 | grep -A3 'side exit reasons'
def negative(name) = name.getbyte(-1)
def last(name) = name.getbyte(name.bytesize - 1)

name = 'private?'
if ARGV[0] == 'last'
  1_000_000.times { last(name) }
else
  1_000_000.times { negative(name) }
end
