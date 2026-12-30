# ruby guards_compare.rb OUT: per association against main, cases a variant fixes, worsens or changes among wrong ones
load = ->(v, d) { File.readlines("#{ARGV[0]}/#{v}-#{d}.txt", chomp: true).to_h { |l| n, r, read, gone = l.split("|", -1); [[n, r], [read, gone]] } }
bad = ->(read, gone) { r, g = read.split(","), gone.split(","); [(g - r).size, (r - g).size] }
%w[0 1].each do |d|
  main = load.("main", d)
  %w[fix limits_own offset none].each do |v|
    cur = load.(v, d); puts "== default=#{d} #{v}  same reads: #{main.all? { |k, x| cur[k][0] == x[0] }}"
    main.keys.group_by(&:first).each do |n, ks|
      fixed = worse = more_lost = 0; ex = nil
      ks.each do |k|
        a, b = bad.(*main[k]), bad.(*cur[k])
        fixed += 1 if a != [0, 0] && b == [0, 0]
        if a == [0, 0] && b != [0, 0] then worse += 1; ex ||= [k[1], main[k], cur[k]] end
        more_lost += 1 if (cur[k][1].split(",") - cur[k][0].split(",") - main[k][1].split(",")).any?
      end
      puts "%-18s fixed=%d broken=%d deletes_new_unread=%d %s" % [n, fixed, worse, more_lost, ex.inspect] if fixed + worse + more_lost > 0
    end
  end
end
