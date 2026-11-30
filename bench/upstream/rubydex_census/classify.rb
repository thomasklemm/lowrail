# frozen_string_literal: true

# Buckets each dead-constant candidate by where else its unqualified name appears in the app's source text:
#   ruby  - another .rb/.rake/.ru/script line names it (rubydex may have missed a reference)
#   view  - only templates (.erb, .haml, .slim, .jbuilder, .builder)
#   config- only .yml/.yaml/.json/.toml
#   js    - only JavaScript/TypeScript
#   none  - nowhere else
#   ruby is split by the matching line: string (inside quotes), symbol, comment, code.
#   ruby classify.rb CENSUS_DIR CORPUS_ROOT > summary.json   (writes CENSUS_DIR/APP.classified.json)
require "json"

census, corpus = ARGV
RUBYISH = %w[.rb .rake .ru .gemspec].freeze
VIEW = %w[.erb .haml .slim .jbuilder .builder .rabl .arb].freeze
CONFIG = %w[.yml .yaml .json .toml].freeze
JS = %w[.js .jsx .ts .tsx .vue .mjs .coffee].freeze
SKIP_DIRS = %w[node_modules .git tmp log vendor public coverage .bundle].freeze

summary = {}
Dir[File.join(census, "*.json")].reject { _1.end_with?(".classified.json") }.sort.each do |path|
  data = JSON.parse(File.read(path))
  app = File.join(corpus, "rdx-#{data["app"]}")
  wanted = data["candidates"].to_h { [_1["name"].split("::").last, []] }
  Dir.glob("**/*", File::FNM_DOTMATCH, base: app).each do |rel|
    next if rel.split("/").any? { SKIP_DIRS.include?(_1) }
    full = File.join(app, rel)
    next unless File.file?(full) && File.size(full) < 2_000_000
    ext = File.extname(rel)
    kind = if RUBYISH.include?(ext) || (ext.empty? && rel.start_with?("bin/")) || %w[Rakefile Gemfile].include?(rel) then :ruby
    elsif VIEW.include?(ext) then :view
    elsif CONFIG.include?(ext) then :config
    elsif JS.include?(ext) then :js
    end
    next unless kind
    File.foreach(full).with_index(1) do |line, no|
      line.scrub.scan(/\b[A-Z][A-Za-z0-9_]*\b/).uniq.each do |word|
        wanted[word] << [kind, "#{rel}:#{no}", line.strip[0, 160]] if wanted.key?(word)
      end
    rescue ArgumentError
      next
    end
  end
  counts = Hash.new(0)
  rows = data["candidates"].map do |c|
    short = c["name"].split("::").last
    own = c["locations"]
    hits = wanted[short].reject { |_, loc, _| own.include?(loc) }
    bucket = if hits.any? { _1[0] == :ruby }
      code = hits.select { _1[0] == :ruby }.map { |_, _, text|
        stripped = text.sub(/#.*/, "")
        if text.start_with?("#") then :comment
        elsif stripped =~ /["'][^"']*\b#{short}\b[^"']*["']/ then :string
        elsif stripped =~ /:#{short}\b/ then :symbol
        elsif stripped.match?(/\b#{short}\b/) then :code
        else :comment
        end
      }
      %i[code string symbol comment].find { code.include?(_1) }.then { "ruby_#{_1}" }
    elsif hits.any? { _1[0] == :view } then "view"
    elsif hits.any? { _1[0] == :config } then "config"
    elsif hits.any? { _1[0] == :js } then "js"
    else "none"
    end
    top = c["locations"].first.to_s.split("/").first(2).join("/")
    counts[bucket] += 1
    c.merge("bucket" => bucket, "dir" => top, "hits" => hits.first(5).map { |k, l, t| "#{k} #{l}: #{t}" })
  end
  File.write(path.sub(/\.json\z/, ".classified.json"), JSON.pretty_generate(rows))
  summary[data["app"]] = { "candidates" => rows.size }.merge(counts.sort.to_h)
end
puts JSON.pretty_generate(summary)
