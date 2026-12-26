# frozen_string_literal: true

# TD1 load driver: replays a weighted route mix (reads and writes, signed in
# and out) against a running server over HTTP keep-alive, from C client
# threads, and writes one JSON line per request (route, status, latency).
#
#   ruby driver.rb APP PLAN.json --port 3900 --requests 3000 [--warmup 1500]
#     [--concurrency 1] [--seed 1] [--out FILE] [--duration SECONDS] [--think MS]
#
# Each client thread signs in as its own member (Lobsters: the login form;
# Mastodon: an OAuth token; Discourse: a user API key) and keeps a second,
# signed-out client. Every response status is checked.
require "net/http"
require "json"
require "optparse"
require "uri"

opts = { port: 3900, requests: 1000, warmup: 0, concurrency: 1, seed: 1, out: nil, duration: nil, think: 0 }
OptionParser.new do |o|
  o.on("--port N", Integer) { opts[:port] = _1 }
  o.on("--requests N", Integer) { opts[:requests] = _1 }
  o.on("--warmup N", Integer) { opts[:warmup] = _1 }
  o.on("--concurrency N", Integer) { opts[:concurrency] = _1 }
  o.on("--seed N", Integer) { opts[:seed] = _1 }
  o.on("--out FILE") { opts[:out] = _1 }
  o.on("--duration S", Float) { opts[:duration] = _1 }
  o.on("--think MS", Float) { opts[:think] = _1 }
end.parse!
APP = ARGV.fetch(0)
PLAN = JSON.parse(File.read(ARGV.fetch(1)))

class Client
  attr_reader :csrf

  def initialize(port, headers = {}, cookies: true)
    @keep_cookies = cookies
    @http = Net::HTTP.new("127.0.0.1", port)
    @http.keep_alive_timeout = 600
    @http.read_timeout = 120
    @http.start
    @cookies = {}
    @headers = { "Host" => "localhost", "X-Forwarded-Proto" => "https", "User-Agent" => "Mozilla/5.0 (X11; Linux x86_64) td1" }.merge(headers)
  end

  def request(method, path, name:, headers: {}, form: nil, json: nil)
    klass = { get: Net::HTTP::Get, post: Net::HTTP::Post, put: Net::HTTP::Put, delete: Net::HTTP::Delete }.fetch(method)
    req = klass.new(path)
    @headers.merge(headers).each { req[_1] = _2 }
    req["X-TD1-Route"] = name
    req["Cookie"] = @cookies.map { "#{_1}=#{_2}" }.join("; ") unless @cookies.empty?
    if form
      req.set_form_data(form)
    elsif json
      req["Content-Type"] = "application/json"
      req.body = JSON.generate(json)
    end
    res = @http.request(req)
    (@keep_cookies ? Array(res.get_fields("set-cookie")) : []).each do |c|
      k, v = c.split(";", 2).first.split("=", 2)
      v.to_s.empty? ? @cookies.delete(k) : @cookies[k] = v
    end
    res
  end

  def add_cookie(pair)
    k, v = pair.split("=", 2)
    @cookies[k] = v
  end

  # Loomio's Vue client echoes the token from its csrftoken cookie
  def csrf_from_cookie(path, cookie, name:)
    res = request(:get, path, name: name)
    raise "#{path}: #{res.code}" unless res.code == "200"
    @csrf = URI.decode_www_form_component(@cookies.fetch(cookie) { raise "no #{cookie} cookie from #{path}" })
  end

  def fetch_csrf(path, name:)
    res = request(:get, path, name: name)
    raise "#{path}: #{res.code}" unless res.code == "200"
    @csrf = res.body[/<meta name="csrf-token" content="([^"]+)"/, 1] || res.body[/name="authenticity_token" value="([^"]+)"/, 1]
    raise "no CSRF token on #{path}" unless @csrf
    @csrf
  end
end

# A route: weight, name, client (:anon or :member), and a lambda returning
# [method, path, options] for this request.
Route = Struct.new(:weight, :name, :who, :build, :ok)

module Mix
  module_function

  def pick(rng, list) = list[rng.rand(list.size)]

  def lobsters(p)
    st = ->(rng) { s = pick(rng, p["stories"]); "/s/#{s[0]}/#{s[1]}" }
    anon = [
      [10, "GET / (out)", ->(_) { "/" }], [5, "GET /recent (out)", ->(_) { "/recent" }],
      [3, "GET /newest (out)", ->(_) { "/newest" }], [12, "GET story (out)", st],
      [3, "GET /t/tag (out)", ->(r) { "/t/#{pick(r, p["tags"])}" }], [3, "GET /~user (out)", ->(r) { "/~#{pick(r, p["usernames"])}" }],
      [3, "GET /comments (out)", ->(_) { "/comments" }], [2, "GET /top (out)", ->(r) { "/top?length=#{pick(r, %w[1d 1w 1y])}" }],
      [2, "GET /rss (out)", ->(_) { "/rss" }],
    ].map { |w, n, f| Route.new(w, n, :anon, ->(r) { [:get, f.(r), {}] }) }
    # ruby-bench's lobsters groups (signed in), weights /3; its /u, /threads/:user
    # and /replies paths now redirect, so their targets are requested.
    member = [
      [5, "GET /users", ->(_) { "/users" }], [5, "GET /active|newest|recent|hottest", ->(r) { pick(r, %w[/active /newest /recent /hottest]) }],
      [3, "GET /rss|privacy|about|settings", ->(r) { pick(r, %w[/rss /privacy /about /settings]) }],
      [3, "GET /top", ->(r) { "/top?length=#{pick(r, %w[1d 1w 1y])}" }],
      [5, "GET /hidden|saved|upvoted", ->(r) { pick(r, %w[/hidden /saved /upvoted/stories]) }],
      [5, "GET /comments|threads|reply", ->(r) {
        pick(r, ["/comments", "/upvoted/comments", "/threads", "/comments/#{pick(r, p["comments"])}/reply"]) }],
      [3, "GET /~user/threads|/~user", ->(r) { u = pick(r, p["usernames"]); pick(r, ["/~#{u}/threads", "/~#{u}"]) }],
      [5, "GET /inbox", ->(r) { pick(r, %w[/inbox/all /inbox/unread]) }],
      [5, "GET story", st], [4, "GET / (in)", ->(_) { "/" }],
    ].map { |w, n, f| Route.new(w, n, :member, ->(r) { [:get, f.(r), {}] }) }
    writes = [
      Route.new(3, "POST story upvote|unvote", :member, ->(r) {
        [:post, "/stories/#{pick(r, p["vote_stories"])}/#{pick(r, %w[upvote unvote])}", { xhr: true }] }),
      Route.new(2, "POST comment (XHR)", :member, ->(r) {
        [:post, "/comments", { xhr: true, form: { "story_id" => pick(r, p["comment_stories"]), "comment" => "TD1 comment #{r.rand(1 << 30)}: a short reply" } }] }),
    ]
    anon + member + writes
  end

  def mastodon(p)
    js = { "Accept" => "application/json" }
    anon = [
      [5, "GET profile (out)", ->(r) { "/@#{pick(r, p["usernames"])}" }, {}],
      [7, "GET status page (out)", ->(r) { s = pick(r, p["statuses"]); "/@#{s[0]}/#{s[1]}" }, {}],
      [5, "GET api status (out)", ->(r) { "/api/v1/statuses/#{pick(r, p["statuses"])[1]}" }, js],
      [4, "GET api account statuses (out)", ->(r) { "/api/v1/accounts/#{pick(r, p["account_ids"])}/statuses" }, js],
      [2, "GET webfinger (out)", ->(r) { "/.well-known/webfinger?resource=acct:#{pick(r, p["usernames"])}@localhost" }, js],
      [2, "GET instance (out)", ->(_) { "/api/v2/instance" }, js],
    ].map { |w, n, f, h| Route.new(w, n, :anon, ->(r) { [:get, f.(r), { headers: h }] }) }
    member = [
      [12, "GET home timeline", ->(_) { "/api/v1/timelines/home" }],
      [6, "GET notifications", ->(_) { "/api/v1/notifications" }],
      [4, "GET public timeline (local)", ->(_) { "/api/v1/timelines/public?local=true" }],
      [4, "GET account statuses", ->(r) { "/api/v1/accounts/#{pick(r, p["account_ids"])}/statuses" }],
      [5, "GET status context", ->(r) { "/api/v1/statuses/#{pick(r, p["statuses"])[1]}/context" }],
      [3, "GET verify credentials", ->(_) { "/api/v1/accounts/verify_credentials" }],
      [2, "GET tag timeline", ->(r) { "/api/v1/timelines/tag/#{pick(r, p["tags"])}" }],
    ].map { |w, n, f| Route.new(w, n, :member, ->(r) { [:get, f.(r), { headers: js }] }) }
    writes = [
      Route.new(4, "POST favourite|unfavourite", :member, ->(r) {
        [:post, "/api/v1/statuses/#{pick(r, p["fav_statuses"])}/#{pick(r, %w[favourite unfavourite])}", { headers: js }] }),
      Route.new(3, "POST status", :member, ->(r) {
        [:post, "/api/v1/statuses", { headers: js, json: { status: "TD1 post #{r.rand(1 << 30)} about #rails", visibility: "public" } }] }),
    ]
    anon + member + writes
  end

  def discourse(p)
    js = { "Accept" => "application/json" }
    bot = { "User-Agent" => "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)" }
    tp = ->(r) { pick(r, p["topics"]) }
    anon = [
      [4, "GET latest (crawler)", ->(_) { "/" }, bot], [8, "GET topic (crawler)", ->(r) { t = tp.(r); "/t/#{t[0]}/#{t[1]}" }, bot],
      [3, "GET category (crawler)", ->(r) { c = pick(r, p["categories"]); "/c/#{c[0]}/#{c[1]}" }, bot],
      [5, "GET latest.json (out)", ->(_) { "/latest.json" }, js], [8, "GET topic.json (out)", ->(r) { "/t/#{tp.(r)[1]}.json" }, js],
      [2, "GET categories.json (out)", ->(_) { "/categories.json" }, js],
      [2, "GET user.json (out)", ->(r) { "/u/#{pick(r, p["usernames"])}.json" }, js],
      [2, "GET search.json (out)", ->(r) { "/search.json?q=#{pick(r, p["search"])}" }, js],
    ].map { |w, n, f, h| Route.new(w, n, :anon, ->(r) { [:get, f.(r), { headers: h }] }) }
    member = [
      [8, "GET latest.json (in)", ->(_) { "/latest.json" }], [10, "GET topic.json (in)", ->(r) { "/t/#{tp.(r)[1]}.json" }],
      [3, "GET notifications.json", ->(_) { "/notifications.json" }], [2, "GET session current", ->(_) { "/session/current.json" }],
      [2, "GET categories.json (in)", ->(_) { "/categories.json" }],
    ].map { |w, n, f| Route.new(w, n, :member, ->(r) { [:get, f.(r), { headers: js }] }) }
    writes = [
      Route.new(4, "POST reply", :member, ->(r) {
        [:post, "/posts.json", { headers: js, json: { topic_id: pick(r, p["reply_topics"]), raw: "TD1 reply #{r.rand(1 << 30)} with **bold** text and a mention of @census2" } }] }),
    ]
    anon + member + writes
  end

  # Loomio: its signed session cookie for HTML pages and the v1 JSON API the Vue client uses, the Bearer user
  # API, and signed-out pages (after the census's Loomio workload).
  def loomio(p)
    js = { "Accept" => "application/json" }
    g = p["group"]
    d = ->(r) { pick(r, p["discussions"]) }
    anon = [
      [5, "GET dashboard (out)", ->(_) { "/dashboard" }],
    ].map { |w, n, f| Route.new(w, n, :anon, ->(r) { [:get, f.(r), {}] }) }
    member = [
      [6, "GET dashboard", ->(_) { "/dashboard" }, {}], [4, "GET group", ->(_) { "/g/#{g[0]}" }, {}],
      [6, "GET discussion", ->(r) { "/d/#{d.(r)[0]}" }, {}],
      [5, "GET boot site", ->(_) { "/api/v1/boot/site" }, js],
      [8, "GET discussion.json", ->(r) { "/api/v1/discussions/#{d.(r)[0]}" }, js],
      [5, "GET poll.json", ->(r) { "/api/v1/polls/#{pick(r, p["polls"])}" }, js],
      [5, "GET notifications", ->(_) { "/api/v1/notifications" }, js],
    ].map { |w, n, f, h| Route.new(w, n, :member, ->(r) { [:get, f.(r), { headers: h }] }) }
    api = [
      Route.new(4, "GET user API discussions", :api, ->(_) { [:get, "/api/user0/discussions?group_id=#{g[1]}", { headers: js }] }),
    ]
    writes = [
      Route.new(3, "POST comment", :member, ->(r) {
        [:post, "/api/v1/comments", { headers: js, csrf: true,
          json: { comment: { body: "TD1 comment #{r.rand(1 << 30)}", parent_type: "Discussion", parent_id: d.(r)[1] } } }] }),
    ]
    anon + member + api + writes
  end
end

class Session
  def initialize(app, plan, port, index)
    @app = app
    @anon = Client.new(port)
    case app
    when "lobsters"
      @member = Client.new(port)
      @member.fetch_csrf("/login", name: "setup login form")
      email = plan["users"][index % plan["users"].size]
      res = @member.request(:post, "/login", name: "setup login", form: { "email" => email, "password" => "td1-password", "authenticity_token" => @member.csrf })
      raise "login failed: #{res.code}" unless res.code == "302"
      @member.fetch_csrf("/", name: "setup csrf")
    when "mastodon"
      @member = Client.new(port, { "Authorization" => "Bearer #{plan["tokens"][index % plan["tokens"].size]}" }, cookies: false)
    when "loomio"
      cookie = plan["cookies"][index % plan["cookies"].size]
      @member = Client.new(port)
      @member.add_cookie(cookie)
      @member.csrf_from_cookie("/dashboard", "csrftoken", name: "setup csrf")
      @api = Client.new(port, { "Authorization" => "Bearer #{plan["api_key"]}" }, cookies: false)
    when "discourse"
      i = index % plan["keys"].size
      # An API client keeps no cookies; with a session cookie Discourse checks CSRF on writes.
      @member = Client.new(port, { "Api-Key" => plan["keys"][i], "Api-Username" => plan["key_users"][i] }, cookies: false)
    end
  end

  def run(route, rng)
    method, path, o = route.build.(rng)
    client = { member: @member, api: @api }.fetch(route.who, @anon)
    headers = (o[:headers] || {}).dup
    headers["X-CSRF-Token"] = client.csrf if o[:csrf]
    if o[:xhr]
      headers["X-Requested-With"] = "XMLHttpRequest"
      headers["X-CSRF-Token"] = client.csrf
      headers["Accept"] ||= "text/javascript, text/html, application/xml, text/xml, */*"
    end
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
    res = client.request(method, path, name: route.name, headers: headers, form: o[:form], json: o[:json])
    t1 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond)
    [res, t0, t1, path]
  end
end

routes = Mix.public_send(APP, PLAN)
table = routes.flat_map { |r| [r] * r.weight }
deadline = opts[:duration] && Process.clock_gettime(Process::CLOCK_MONOTONIC) + opts[:duration]
out = opts[:out] ? File.open(opts[:out], "w") : nil
lock = Mutex.new
errors = Hash.new(0)
done = 0
total = opts[:warmup] + opts[:requests]
counter = 0

threads = Array.new(opts[:concurrency]) do |i|
  Thread.new do
    session = Session.new(APP, PLAN, opts[:port], i)
    rng = Random.new(opts[:seed] * 1000 + i)
    loop do
      n = lock.synchronize { counter += 1 }
      break if n > total && !deadline
      break if deadline && Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      route = table[rng.rand(table.size)]
      res, t0, t1, path = session.run(route, rng)
      ok = route.build && (res.code.start_with?("2") || (res.code == "302" && route.name.start_with?("POST")))
      lock.synchronize do
        errors["#{route.name} #{res.code}"] += 1 unless ok
        if n > opts[:warmup] || deadline
          done += 1
          out&.puts(JSON.generate({ "route" => route.name, "status" => res.code.to_i, "t0" => t0, "lat" => t1 - t0, "thread" => i, "path" => path }))
        end
      end
      sleep(opts[:think] / 1000.0) if opts[:think] > 0
    end
  end
end
threads.each(&:join)
out&.close
warn "done #{done} measured requests (#{opts[:warmup]} warmup); errors: #{errors.empty? ? "none" : errors.inspect}"
exit(errors.values.sum > [total / 100, 1].max ? 1 : 0)
