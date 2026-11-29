# frozen_string_literal: true

# Which encodings have a character longer than one byte whose last byte is a Mash suffix byte?
#   ruby trail_bytes.rb [ENCODING]   (without an argument: every non-dummy ASCII-compatible encoding, 8 at a time)
# Checks every 2-, 3- and 4-byte sequence ending in ? ! = or _.
SUFFIX_BYTES = { 0x3F => '?', 0x21 => '!', 0x3D => '=', 0x5F => '_' }.freeze

def one_char?(bytes, enc)
  s = bytes.pack('C*').force_encoding(enc)
  s.valid_encoding? && s.length == 1
end

def scan(enc)
  found = Hash.new { |h, k| h[k] = [] }
  SUFFIX_BYTES.each_key do |last|
    (0x80..0xFF).each do |b1|
      found[last] << [b1, last] if one_char?([b1, last], enc)
      (0..0xFF).each do |b2|
        found[last] << [b1, b2, last] if one_char?([b1, b2, last], enc)
        (0..0xFF).each do |b3|
          found[last] << [b1, b2, b3, last] if one_char?([b1, b2, b3, last], enc)
        end
      end
    end
  end
  found
end

if ARGV[0]
  enc = Encoding.find(ARGV[0])
  found = scan(enc)
  if found.empty?
    puts "#{enc}: none"
  else
    found.each do |last, list|
      samples = list.filter_map do |bytes|
        utf8 = bytes.pack('C*').force_encoding(enc).encode('UTF-8')
        "#{utf8} #{bytes.map { |b| format('%02X', b) }.join}"
      rescue StandardError
        nil
      end
      puts "#{enc}: #{list.size} characters end in #{SUFFIX_BYTES[last].inspect} (lengths #{list.map(&:size).tally}); " \
           "#{samples.size} have a Unicode mapping, such as #{samples.each_slice([samples.size / 12, 1].max).map(&:first).first(12).join(', ')}"
    end
  end
else
  encs = Encoding.list.reject(&:dummy?).select(&:ascii_compatible?).map(&:to_s).sort
  queue = Queue.new
  encs.each { |e| queue << e }
  results = Queue.new
  8.times.map do
    Thread.new do
      while (e = begin; queue.pop(true); rescue ThreadError; nil; end)
        results << IO.popen([RbConfig.ruby, __FILE__, e], &:read)
      end
    end
  end.each(&:join)
  lines = []
  lines << results.pop until results.empty?
  none, some = lines.flat_map(&:lines).map(&:chomp).partition { |l| l.end_with?(': none') }
  puts RUBY_DESCRIPTION, "#{encs.size} ASCII-compatible encodings; none in #{none.size}: #{none.map { |l| l.sub(': none', '') }.sort.join(', ')}"
  puts some.sort
end
