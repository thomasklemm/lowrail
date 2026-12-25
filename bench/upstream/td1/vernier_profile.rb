# frozen_string_literal: true

require "json"

# Reads a Vernier profile (Firefox format) in either layout: per-thread tables
# with stackTable.prefix and stackTable.category (older Vernier output), or one
# set of shared tables with stackTable.prefixOffset, categories on frames and
# file names through funcTable.source (newer). Gives per thread its samples and,
# per stack, the function indexes from leaf to root and the leaf's category.
class VernierProfile
  Thread = Struct.new(:name, :stacks, :weights, :times, :frames_of, :category_of, :func_name, :func_file, :func_line, keyword_init: true)

  attr_reader :categories, :interval_ms, :threads

  def initialize(path)
    j = JSON.parse(File.read(path))
    @categories = j["meta"]["categories"].map { _1["name"] }
    @interval_ms = j["meta"]["interval"].to_f
    shared = j["shared"] && reader(j["shared"])
    @threads = j["threads"].map do |th|
      r = th["frameTable"] ? reader(th) : shared
      s = th["samples"]
      Thread.new(name: th["name"].to_s, stacks: s["stack"], weights: s["weight"] || Array.new(s["length"], 1), times: s["time"],
        frames_of: r[:frames_of], category_of: r[:category_of], func_name: r[:func_name], func_file: r[:func_file], func_line: r[:func_line])
    end
  end

  private

  def reader(t)
    str = t["stringArray"]
    st, ft, fu = t["stackTable"], t["frameTable"], t["funcTable"]
    func_name = fu["name"].map { str[_1] }
    func_file = if fu["fileName"]
      fu["fileName"].map { _1 && str[_1] }
    else
      fu["source"].map { |src| src && t["sources"]["filename"][src] && str[t["sources"]["filename"][src]] }
    end
    prefix = if st["prefix"]
      st["prefix"]
    else
      st["prefixOffset"].each_with_index.map { |off, i| off.to_i.zero? ? nil : i - off }
    end
    stack_cat = st["category"] || st["frame"].map { ft["category"][_1] }
    cache = {}
    frames_of = lambda do |sk|
      cache[sk] ||= begin
        list = []
        k = sk
        while k
          list << ft["func"][st["frame"][k]]
          k = prefix[k]
        end
        list
      end
    end
    { frames_of: frames_of, category_of: ->(sk) { stack_cat[sk] }, func_name: func_name, func_file: func_file, func_line: fu["lineNumber"] }
  end
end

class VernierProfile
  # Who owns a frame, from its file: a Rails component, a gem, Ruby core or stdlib, the app, the probe.
  def self.owner(file)
    return "Ruby core" if file.nil? || file.empty? || file.start_with?("<internal:", "<cfunc>")
    # Newer Vernier abbreviates: gem:NAME-VERSION:path, rubylib:VERSION:file, app-relative paths.
    return "Rails/#{$1}" if file =~ /\Agem:rails-\h+:([a-z_]+)\//
    return $1 if file =~ /\Agem:(.+?)-\d[^:]*:/
    return "Ruby stdlib/#{File.basename($1, ".rb")}" if file =~ /\Arubylib:[^:]*:(.+)\z/
    return "app" if file.match?(%r{\A(app|config|lib|db|extras|vendor)/})
    return "Rails/#{$1}" if file =~ %r{/bundler/gems/rails-[0-9a-f]+/([a-z_]+)/}
    return "Ruby stdlib/#{File.basename(file, ".rb")}" if file =~ %r{/lib/ruby/\d+\.\d+\.\d+/} && file !~ %r{/gems/}
    return $1 if file =~ %r{/gems/(?:\d+\.\d+\.\d+[^/]*/)?(?:bundler/)?gems/([^/]+?)-(?:\d[^/]*|[0-9a-f]{12})/}
    return "app vendor/#{$1}" if file =~ %r{/\.corpus/census[^/]*/vendor/(?:[^/]+/)*?([^/]+)/lib/}
    return "app" if file =~ %r{/\.corpus/census[^/]*/}
    return "TD1 probe" if file.include?("bench/upstream/td1")
    return "Ruby core" if file.include?("/rubies/")
    "other"
  end

  def self.short(file) = file.to_s.sub(%r{.*/(?:bundler/)?gems/}, "").sub(%r{.*/\.corpus/census[^/]*/}, "app:")
end
