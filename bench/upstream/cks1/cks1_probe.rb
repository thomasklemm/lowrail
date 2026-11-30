# Differential probe for CKS1: run once per Rails tree, diff the outputs.
#   ruby -I TREE/activesupport/lib -I TREE/actionpack/lib cks1_probe.rb [pass]
# pass: plain | prepend_handle_options | prepend_writer | serializer_upgrade
require "action_dispatch"
require "action_dispatch/middleware/cookies"
require "active_support/all"
require "active_support/key_generator"
require "active_support/messages/rotation_configuration"

FIXED = Time.utc(2026, 1, 2, 3, 4, 5)
Time.singleton_class.prepend(Module.new { def now = FIXED })

PASS = ARGV[0] || "plain"
CALLS = []

case PASS
when "prepend_handle_options"
  ActionDispatch::Cookies::CookieJar.prepend(Module.new do
    def handle_options(options)
      CALLS << [:handle_options, options.keys]
      options[:path] = "/app" unless options[:path]&.start_with?("/app")
      super
    end
  end)
when "prepend_writer"
  ActionDispatch::Cookies::CookieJar.prepend(Module.new do
    def []=(name, options)
      CALLS << [:cookie_jar_writer, name, options.class]
      super
    end
  end)
end

def new_request(cookies = {}, serializer: :json)
  env = Rack::MockRequest.env_for("http://www.nextangle.com/")
  req = ActionDispatch::Request.new(env)
  req.set_header("action_dispatch.key_generator", ActiveSupport::KeyGenerator.new("b" * 64, iterations: 2))
  req.set_header("action_dispatch.cookies_rotations", ActiveSupport::Messages::RotationConfiguration.new)
  req.set_header("action_dispatch.secret_key_base", "b" * 64)
  req.set_header("action_dispatch.use_authenticated_cookie_encryption", true)
  req.set_header("action_dispatch.signed_cookie_salt", "signed cookie")
  req.set_header("action_dispatch.encrypted_cookie_salt", "encrypted cookie")
  req.set_header("action_dispatch.encrypted_signed_cookie_salt", "signed encrypted cookie")
  req.set_header("action_dispatch.authenticated_encrypted_cookie_salt", "authenticated encrypted cookie")
  req.set_header("action_dispatch.cookies_same_site_protection", proc { :lax })
  req.set_header("action_dispatch.cookies_serializer", serializer)
  req.set_header("action_dispatch.use_cookies_with_metadata", true)
  req.cookie_jar.update(cookies)
  req
end

JARS = {
  "plain" => ->(j) { j },
  "permanent" => ->(j) { j.permanent },
  "signed" => ->(j) { j.signed },
  "encrypted" => ->(j) { j.encrypted },
  "signed_or_encrypted" => ->(j) { j.signed_or_encrypted },
  "permanent.signed" => ->(j) { j.permanent.signed },
  "permanent.encrypted" => ->(j) { j.permanent.encrypted },
  "signed.permanent" => ->(j) { j.signed.permanent },
  "encrypted.permanent" => ->(j) { j.encrypted.permanent },
  "permanent.permanent" => ->(j) { j.permanent.permanent },
}

class LoggingHash < Hash
  def []=(k, v)
    CALLS << [:subclass_aset, k]
    super
  end
  def [](k)
    CALLS << [:subclass_aref, k]
    super
  end
end

class CountingHash < Hash
  def symbolize_keys!
    CALLS << [:subclass_symbolize_keys!]
    super
  end
end

class TransformHash < Hash
  def transform_keys!(*)
    CALLS << [:subclass_transform_keys!]
    super
  end
end

KeyObj = Struct.new(:n) { def to_sym = :value }
BadKey = Struct.new(:n) { def to_sym = raise("nope") }

INPUTS = {
  "string" => -> { "v" },
  "integer" => -> { 42 },
  "nil" => -> { nil },
  "sym hash" => -> { { value: "v" } },
  "string keys" => -> { { "value" => "v", "expires" => Time.utc(2030, 1, 1), "path" => "/p", "httponly" => true, "secure" => true, "same_site" => :strict } },
  "domain all" => -> { { value: "v", domain: :all } },
  "domain all string tld" => -> { { "value" => "v", "domain" => "all", "tld_length" => 2 } },
  "domain array" => -> { { value: "v", domain: %w[.nextangle.com other.com] } },
  "domain proc" => -> { { value: "v", domain: ->(r) { r.host } } },
  "duration" => -> { { value: "v", expires: 1.hour } },
  "nil expires" => -> { { value: "v", expires: nil } },
  "nil value" => -> { { value: nil } },
  "no value" => -> { { path: "/x" } },
  "mixed collision" => -> { { "value" => "a", value: "b" } },
  "mixed collision rev" => -> { { value: "b", "value" => "a" } },
  "integer value" => -> { { value: 7 } },
  "array value" => -> { { value: [1, "a"] } },
  "frozen" => -> { { value: "v" }.freeze },
  "frozen string keys" => -> { { "value" => "v" }.freeze },
  "hwia" => -> { ActiveSupport::HashWithIndifferentAccess.new(value: "v") },
  "ordered options" => -> { ActiveSupport::OrderedOptions.new.tap { _1[:value] = "v" } },
  "logging subclass" => -> { LoggingHash.new.tap { |h| h.store("value", "v"); h.store(:path, "/s") } },
  "counting subclass" => -> { CountingHash.new.tap { |h| h.store("value", "v") } },
  "transform subclass" => -> { TransformHash.new.tap { |h| h.store("value", "v") } },
  "default proc" => -> { Hash.new { |h, k| "dflt-#{k}" }.merge!("value" => "v") },
  "singleton symbolize" => -> { h = { "value" => "v" }; h.define_singleton_method(:symbolize_keys!) { CALLS << [:singleton_symbolize_keys!]; super() }; h },
  "key object" => -> { { KeyObj.new(1) => "kv" } },
  "bad key" => -> { { BadKey.new(1) => "x", value: "v" } },
  "big" => -> { { value: "x" * 5000 } },
  "secure" => -> { { value: "v", secure: true } },
}

def show(o)
  case o
  when Hash then "#{o.class}{" + o.map { |k, v| "#{k.inspect}=>#{show(v)}" }.join(", ") + "}"
  when Proc then "proc"
  when Time, ActiveSupport::TimeWithZone then o.utc.iso8601
  when String then o.length > 60 ? "str(#{o.length})" : o.inspect
  else o.inspect
  end
end

def mask(name_jar, opts)
  return show(opts) unless name_jar.include?("encrypted")
  return show(opts) unless opts.is_a?(Hash)
  show(opts.to_h.merge(value: opts[:value].is_a?(String) ? "enc(#{opts[:value].length})" : opts[:value]))
end

def roundtrip(jar_name, set_cookies)
  return "" unless jar_name.match?(/signed|encrypted/)
  req2 = new_request(set_cookies.transform_values { _1[:value] })
  reader = jar_name.include?("encrypted") ? req2.cookie_jar.encrypted : req2.cookie_jar.signed
  set_cookies.keys.map { |k| "#{k}->#{reader[k].inspect}" }.join(",")
end

def run(label, jar_name, input_name, writes: 1, preset: {})
  CALLS.clear
  req = new_request(preset)
  root = req.cookie_jar
  jar = JARS.fetch(jar_name).call(root)
  input = nil
  rets = []
  err = nil
  begin
    writes.times do
      input = INPUTS.fetch(input_name).call
      rets << jar.public_send(:[]=, "c", input)
    end
  rescue Exception => e
    err = "#{e.class}: #{e.message[0, 120]}"
  end
  set = root.instance_variable_get(:@set_cookies)
  resp = ActionDispatch::Response.new
  header = begin
    root.write(resp)
    v = resp.get_header("set-cookie")
    jar_name.include?("encrypted") ? Array(v).map { _1.sub(/=[^;]*/, "=ENC") } : v
  rescue Exception => e
    "write raised #{e.class}"
  end
  puts [label, jar_name, input_name,
        "ret=#{rets.map { mask(jar_name, _1) }.join("|")}",
        "err=#{err}",
        "input=#{input.class}:#{mask(jar_name, input)} frozen=#{input.frozen?}",
        "set=#{set.map { |k, v| "#{k}:#{mask(jar_name, v)}#{v.equal?(input) ? "(same obj)" : ""}" }.join(",")}",
        "jar=#{root.to_h.transform_values { jar_name.include?("encrypted") && _1.is_a?(String) ? "enc" : _1 }.inspect}",
        "upgraded=#{root.instance_variable_get(:@upgraded_cookies).to_a.inspect}",
        "header=#{header.inspect}",
        "read=#{roundtrip(jar_name, set)}",
        "calls=#{CALLS.inspect}"].join(" ; ")
end

if PASS == "serializer_upgrade"
  # A cookie signed with the marshal serializer, read with :hybrid, rewrites itself through []=.
  [[:signed, "signed"], [:encrypted, "encrypted"]].each do |kind, jar_name|
    old = new_request({}, serializer: :marshal)
    old.cookie_jar.public_send(kind)["c"] = { value: "old", path: "/old" }
    dumped = old.cookie_jar.instance_variable_get(:@set_cookies)["c"][:value]
    req = new_request({ "c" => dumped }, serializer: :hybrid)
    v = req.cookie_jar.public_send(kind)["c"]
    set = req.cookie_jar.instance_variable_get(:@set_cookies)
    puts ["upgrade", jar_name, "read=#{v.inspect}", "set=#{set.map { |k, o| "#{k}:#{mask(jar_name, o)}" }.join(",")}",
          "upgraded=#{req.cookie_jar.instance_variable_get(:@upgraded_cookies).to_a.inspect}", "read2=#{roundtrip(jar_name, set)}"].join(" ; ")
  end
  exit
end

JARS.each_key do |j|
  INPUTS.each_key do |i|
    run("once", j, i)
  end
  run("twice", j, "sym hash", writes: 2)
  run("twice expires", j, "duration", writes: 2)
  run("preset same", j, "string", preset: { "c" => "v" })
  # A committed jar refuses writes.
  CALLS.clear
  req = new_request
  req.cookie_jar.commit!
  err = begin; JARS.fetch(j).call(req.cookie_jar)["c"] = "v"; nil; rescue => e; "#{e.class}: #{e.message}"; end
  puts ["committed", j, "err=#{err}"].join(" ; ")
end
