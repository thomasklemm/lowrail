# frozen_string_literal: true

# Page-level sharing scan of a preforked server, run as root (pagemap PFNs and
# /proc/kpagecount need CAP_SYS_ADMIN; nothing is written to the processes):
#   sudo ruby cowscan.rb snapshot OUT.bin PID...
# For every present page of every mapping: virtual page, physical frame and
# map count. cow.rb compares two snapshots (classify below).
require "json"

module CowScan
  PAGE = 4096
  PFN_MASK = (1 << 55) - 1
  module_function

  def vmas(pid)
    File.readlines("/proc/#{pid}/maps").map do |line|
      range, perms, _off, _dev, inode, name = line.split(" ", 6)
      a, b = range.split("-").map { _1.to_i(16) }
      [a, b, perms, inode.to_i, name.to_s.strip]
    end
  end

  def snapshot(pid, kpagecount)
    pm = File.open("/proc/#{pid}/pagemap", "rb")
    out = { pid: pid, vmas: vmas(pid), pages: {} }
    out[:vmas].each do |a, b, _perms, _inode, name|
      next if name == "[vsyscall]"
      n = (b - a) / PAGE
      pm.seek(a / PAGE * 8)
      data = pm.read(n * 8)&.unpack("Q*") || []
      data.each_with_index do |e, i|
        next unless e[63] == 1
        pfn = e & PFN_MASK
        kpagecount.seek(pfn * 8)
        count = kpagecount.read(8).unpack1("Q")
        out[:pages][a / PAGE + i] = [pfn, count]
      end
    end
    out[:smaps_rollup] = File.read("/proc/#{pid}/smaps_rollup").scan(/^(\w+):\s+(\d+) kB/).to_h { [_1, _2.to_i] }
    out
  end

  # Class of the mapping a page belongs to.
  def region(vma, heap_pages)
    a, _b, perms, inode, name = vma
    return "stack" if name == "[stack]"
    return "malloc-main ([heap])" if name == "[heap]"
    return "file:#{File.basename(name)}" if inode != 0
    return "jit-code" if perms.include?("x")
    :anon
  end

  # Classify each present page of a worker at snapshot s1, against the master at
  # s0 (just after all workers booted) and the worker itself at s0.
  # heap_pages: virtual page numbers inside Ruby heap pages (optional).
  def classify(worker0, worker1, master0, master1, heap_pages = nil)
    vma_of = worker1[:vmas].sort_by(&:first)
    starts = vma_of.map(&:first)
    result = Hash.new { |h, k| h[k] = Hash.new(0) }
    worker1[:pages].each do |vpn, (pfn, count)|
      addr = vpn * PAGE
      i = starts.bsearch_index { _1 > addr }
      i = (i || starts.size) - 1
      vma = vma_of[i]
      reg = region(vma, heap_pages)
      reg = heap_pages&.include?(vpn) ? "ruby-heap" : "anon (malloc arenas, other mmap)" if reg == :anon
      m0 = master0[:pages][vpn]
      m1 = master1[:pages][vpn]
      w0 = worker0[:pages][vpn]
      kind =
        if m1 && m1[0] == pfn then :shared_with_master
        elsif count > 1 then :shared_with_sibling
        elsif m0.nil? then :new
        elsif w0 && w0[0] != m0[0] then :copied_before_s0
        elsif w0.nil? then :copied_or_faulted_after_s0
        elsif w0[0] != pfn then :copied_by_worker
        else :orphaned_by_others
        end
      result[reg][kind] += 1
    end
    result
  end
end

if $PROGRAM_NAME == __FILE__
  cmd, out, *pids = ARGV
  abort "usage: cowscan.rb snapshot OUT.bin PID..." unless cmd == "snapshot" && out && pids.any?
  kpc = File.open("/proc/kpagecount", "rb")
  data = pids.to_h { |pid| [Integer(pid), CowScan.snapshot(Integer(pid), kpc)] }
  File.binwrite(out, Marshal.dump(data))
  File.chmod(0o644, out)
end
