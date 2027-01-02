%w[activesupport activemodel activerecord].each { $:.unshift "#{ENV.fetch('RAILS_DIR')}/#{_1}/lib" }
require 'active_record'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: "probe-#{Process.pid}.sqlite3")
ActiveRecord::Encryption.configure(primary_key: 'a' * 32, deterministic_key: 'b' * 32, key_derivation_salt: 'c' * 32)
DB = ActiveRecord::Base.lease_connection
def reset
  [:Root, :Admin, :User, :Copy].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  { users: 255, admins: 500, roots: 100, free: nil }.each do |name, limit|
    DB.create_table(name, force: true) { |t| t.string :phone, limit: limit; t.string :nick, limit: 8 }
  end
  DB.schema_cache.clear!
  Object.class_eval 'class User < ActiveRecord::Base; encrypts :phone; end; class Admin < User; end; class Root < Admin; end'
end
def test(label)
  return if ENV['ONLY'] && !label.match?(Regexp.new(ENV['ONLY']))
  reset
  puts "#{label}: #{yield.inspect}"
rescue => e
  puts "#{label}: #{e.class}: #{e.message[0,125]}"
end
def err(r)
  r.valid?
  r.errors.details[:phone].map { |e| e[:count] || e[:error] }
end
def listing(klass) = klass.validators_on(:phone).map { _1.options[:maximum] }
def wide(klass, n = 501) = klass.new(phone: '1' * n)
def check(k, n = 501) = [err(wide(k, n)), listing(k)]
def resize(to)
  DB.change_column(:users, :phone, :string, limit: to)
  User.reset_column_information
end
test('PR text') { user = User.create!(phone: '1'); resize(510); user.update!(phone: '1' * 300) }
test('old child shrink') { r = wide(Admin, 101); resize(100); User.load_schema; [err(r), listing(Admin), Admin.columns_hash['phone'].limit, err(r)] }
test('old parent widen') { r = wide(User, 300); resize(510); [err(r), listing(User), User.columns_hash['phone'].limit, err(r)] }
test('old child widen') { r = wide(Admin, 300); resize(510); User.load_schema; [err(r), listing(Admin), Admin.columns_hash['phone'].limit, err(r)] }
test('old child shrink update') { r = Admin.create!(phone: '1'); resize(100); User.load_schema; [r.update(phone: '1' * 101), r.errors.details] }
test('old child shrink save') { r = wide(Admin, 101); resize(100); User.load_schema; [r.save, r.errors.details] }
test('altered table old record') { r = wide(User, 300); User.table_name = 'admins'; [err(r), listing(User), User.columns_hash['phone'].limit, err(r)] }
test('right after adding encrypts') { r = wide(Admin, 300); r.nick = 'a' * 9; User.encrypts :nick; User.load_schema; r.valid?; r.errors.details }
test('same count after') { User.load_schema; User.validates :phone, length: {maximum: 255}; check(User) }
test('same count before') { User.validates :phone, length: {maximum: 255}; check(User) }
test('same count subclass') { User.load_schema; Admin.validates :phone, length: {maximum: 255}; check(Admin) }
test('reader counts') do
  [User, Admin, Root].each(&:load_schema)
  [1, 300].map do |n|
    r = wide(Root, n)
    calls = 0
    r.define_singleton_method(:phone) { calls += 1; super() }
    [err(r), calls]
  end
end
test('late validation') do
  User.load_schema
  User.validate { self.phone = '1' * 300 }
  User.reset_column_information; User.load_schema
  r = wide(User, 1)
  [err(r), r.phone.length, r.save]
end
test('same table late validating after parent') do
  User.load_schema
  Admin.validate { self.phone = '1' * 300 }
  r = wide(Admin, 1)
  [err(r), r.phone.length]
end
test('thread') do
  User.validate { Thread.new { resize = self.class; resize.reset_column_information; resize.load_schema }.value }
  [check(User), check(Admin)]
end
test('thread narrower table') do
  User.validate { Thread.new { self.class.table_name = 'roots'; self.class.load_schema }.value }
  check(User,101)
end
test('filter eq') do
  v = Object.new
  def v.validate(r); end
  def v.==(x) = true
  User.validate v
  check(User)
end
test('skip callback') do
  User.load_schema
  User.skip_callback(:validate, User.validators_on(:phone).first)
  check(User)
end
test('becomes marshal') do
  Admin.table_name = 'admins'; Root.table_name = 'roots'
  r = wide(User, 300)
  [r.becomes(Admin),r.becomes(Root),Marshal.load(Marshal.dump(r.becomes(Admin))),r.dup,r.clone].map {err(_1)}
end
[:dup,:clone].product([false,true]).each do |method, loaded|
  test("#{method} class #{loaded}") do
    User.load_schema if loaded
    Object.const_set(:Copy,User.public_send(method))
    Copy.table_name = 'admins'
    [check(Copy), check(User), check(Copy), listing(User), listing(Copy)]
  end
end
[0,1,2].permutation.each do |a,b,c|
  test("order #{a}#{b}#{c}") do
    Admin.table_name = 'admins'; Root.table_name = 'roots'
    ks = [User,Admin,Root]
    ks.values_at(a,b,c).each(&:load_schema)
    ks.map {check(_1)}
  end
  test("clear #{a}#{b}#{c}") do
    ks = [User,Admin,Root]
    ks[a].load_schema; ks[b].load_schema; ks[b].clear_validators!; ks[c].load_schema
    [ks.map {check(_1)}, ks.each(&:reset_column_information).map {check(_1)}]
  end
end
