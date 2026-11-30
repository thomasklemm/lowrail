# frozen_string_literal: true

# What a worker writes to the Ruby heap pages it inherited, and what it fills
# lazily, from a cow.rb --detail run directory:
#   ruby cowattr.rb RUN_DIR OUT.json
# Inputs: master.heap.json (ObjectSpace.dump_all before fork, allocations traced
# since boot), PID.heap.json (each worker's dump after both warm rounds), s0.bin
# and s2.bin (cowscan snapshots).
# For every 4 KiB page of an inherited Ruby heap page that the worker copied, the
# objects overlapping it are compared between the master's and the worker's
# dumps: a master object gone (freed after fork), a new object in an inherited
# slot (allocated after fork), the same object with changed contents (mutated:
# shape, ivars, length, size or memsize), the same object promoted to old, or
# nothing visible (unexplained: GC bookkeeping in the slot, or a write the dump
# does not show). Lazy fill: objects allocated after fork and alive at the end.
require "json"
require_relative "cowscan"

dir, out = ARGV
abort "usage: cowattr.rb RUN_DIR OUT.json" unless dir && out

FP_KEYS = %w[shape_id ivars length size bytesize memsize embedded capacity].freeze

def site(obj) = obj["file"] ? "#{obj["file"]}:#{obj["line"]}" : "(untraced)"

def owner(path)
  return "(untraced)" if path.nil? || path == "(untraced)"
  case path
  when %r{/bundler/gems/rails-\h+/(\w+)/} then "rails/#{$1}"
  when %r{/\.corpus/[^/]+/} then "app"
  when %r{/bench/upstream/} then "harness"
  when %r{/gems/([^/]+?)-\d[^/]*/} then "gem/#{$1}"
  when %r{/lib/ruby/\d} then "ruby/stdlib"
  else "other"
  end
end

def load_dump(path)
  objs = {}
  File.foreach(path) do |line|
    next unless line.start_with?('{"address"')
    o = JSON.parse(line)
    addr = o["address"].to_i(16)
    fp = FP_KEYS.map { o[_1] }.join("|")
    objs[addr] = [o["type"] + (o["imemo_type"] ? ":#{o["imemo_type"]}" : ""), site(o), fp, o["slot_size"] || 40,
      o["memsize"] || 0, o.dig("flags", "old") ? 1 : 0, o["generation"], o["class"]]
  end
  objs
end

s0 = Marshal.load(File.binread(File.join(dir, "s0.bin")))
s2 = Marshal.load(File.binread(File.join(dir, "s2.bin")))
summary = JSON.parse(File.read(File.join(dir, "summary.json")))
master_pid = summary.dig("master", "pid")
master_gc = summary.dig("master", "stats", "gc", "count")
warn "loading master dump"
master = load_dump(File.join(dir, "master.heap.json"))
# Heap pages: 64 KiB-aligned bodies holding a master object.
master_heap = master.keys.map { _1 & ~0xFFFF }.uniq.to_h { [_1, true] }
sorted_master = master.keys.sort

result = { app: summary["app"], arm: summary["arm"], master_objects: master.size, master_heap_pages_64k: master_heap.size,
  workers: {} }
summary["worker"].each_key do |pid_s|
  pid = Integer(pid_s)
  path = File.join(dir, "#{pid}.heap.json")
  next unless File.exist?(path)
  warn "worker #{pid}"
  worker = load_dump(path)
  sorted_worker = worker.keys.sort
  w0 = s0.fetch(pid)
  w2 = s2.fetch(pid)
  m0 = s0.fetch(master_pid)
  m2 = s2.fetch(master_pid)
  copied = []
  w2[:pages].each do |vpn, (pfn, count)|
    addr = vpn * 4096
    next unless master_heap[addr & ~0xFFFF]
    m = m0[:pages][vpn]
    next unless m
    next if (m2[:pages][vpn]&.first == pfn) || count > 1
    w = w0[:pages][vpn]
    copied << [vpn, w && w[0] == m[0] && w[0] != pfn ? :by_worker : (w && w[0] != m[0] ? :before_s0 : :other)]
  end
  overlapping = lambda do |sorted, page|
    lo = page - 640
    i = sorted.bsearch_index { _1 >= lo } || sorted.size
    found = []
    while i < sorted.size && sorted[i] < page + 4096
      found << sorted[i]
      i += 1
    end
    found
  end
  causes = Hash.new(0)
  only = Hash.new(0)
  mutated_sites = Hash.new { |h, k| h[k] = [0, 0] }
  new_sites = Hash.new { |h, k| h[k] = [0, 0] }
  freed_sites = Hash.new { |h, k| h[k] = [0, 0] }
  copied.each do |vpn, _how|
    page = vpn * 4096
    page_causes = {}
    addrs = (overlapping.call(sorted_master, page) + overlapping.call(sorted_worker, page)).uniq
    page_mut = []
    page_new = []
    page_freed = []
    addrs.each do |a|
      mo = master[a]
      wo = worker[a]
      slot = (mo || wo)[3]
      next unless a + slot > page && a < page + 4096
      if mo && wo && mo[0] == wo[0] && mo[1] == wo[1] && mo[6] == wo[6]
        if mo[2] != wo[2]
          page_causes[:mutated] = true
          page_mut << "#{mo[0]} #{mo[1]}"
        elsif mo[5] != wo[5]
          page_causes[:promoted] = true
        end
      else
        if mo
          page_causes[:freed] = true
          page_freed << "#{mo[0]} #{mo[1]}"
        end
        if wo
          page_causes[:new] = true
          page_new << "#{wo[0]} #{wo[1]}"
        end
      end
    end
    page_causes[:unexplained] = true if page_causes.empty?
    page_causes.each_key { causes[_1] += 1 }
    only[page_causes.keys.first] += 1 if page_causes.size == 1
    sole = page_causes.size == 1
    page_mut.tally.each { |k, n| mutated_sites[k][0] += n; mutated_sites[k][1] += 1 if sole }
    page_new.tally.each { |k, n| new_sites[k][0] += n; new_sites[k][1] += 1 if sole }
    page_freed.tally.each { |k, n| freed_sites[k][0] += n; freed_sites[k][1] += 1 if sole }
  end
  # Objects allocated after fork and alive at the end of warm-up, by owner and site.
  lazy = Hash.new { |h, k| h[k] = [0, 0] }
  lazy_owner = Hash.new { |h, k| h[k] = [0, 0] }
  worker.each do |a, wo|
    mo = master[a]
    next if mo && mo[0] == wo[0] && mo[1] == wo[1] && mo[6] == wo[6]
    next if wo[6] && master_gc && wo[6] < master_gc
    file = wo[1].sub(/:\d+\z/, "")
    lazy["#{wo[0]} #{wo[1]}"][0] += 1
    lazy["#{wo[0]} #{wo[1]}"][1] += wo[4] + wo[3]
    lazy_owner[owner(file)][0] += 1
    lazy_owner[owner(file)][1] += wo[4] + wo[3]
  end
  by_owner = lambda do |sites|
    agg = Hash.new { |h, k| h[k] = [0, 0] }
    sites.each { |k, (n, sole)| o = owner(k.split(" ", 2)[1].sub(/:\d+\z/, "")); agg[o][0] += n; agg[o][1] += sole }
    agg.sort_by { -_2[0] }.to_h
  end
  top = ->(h, n = 60) { h.sort_by { -_2[0] }.first(n).to_h }
  result[:workers][pid] = {
    copied_heap_pages_4k: copied.size, copied_how: copied.map(&:last).tally,
    pages_by_cause: causes, pages_by_sole_cause: only,
    mutated: { by_owner: by_owner.call(mutated_sites), top: top.call(mutated_sites) },
    new_in_inherited_slots: { by_owner: by_owner.call(new_sites), top: top.call(new_sites) },
    freed: { by_owner: by_owner.call(freed_sites), top: top.call(freed_sites) },
    lazy_fill: { objects: lazy.sum { _2[0] }, bytes: lazy.sum { _2[1] }, by_owner: lazy_owner.sort_by { -_2[1] }.to_h,
      top: lazy.sort_by { -_2[1] }.first(80).to_h },
  }
end
File.write(out, JSON.pretty_generate(result))
