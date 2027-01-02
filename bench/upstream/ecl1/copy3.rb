ENV['ONLY']='^copy3'
require_relative 'probe'
[:dup, :clone].each do |op|
  test("copy3 ignored column #{op}") do
    User.load_schema
    Object.const_set(:Copy, User.public_send(op))
    User.ignored_columns = [:phone]
    User.load_schema
    record = Copy.new(phone: '1' * 256)
    [Copy.columns_hash['phone'].limit, listing(Copy), record.valid?, record.errors.details, record.save, Copy.first&.phone&.length]
  end
  test("copy3 other table #{op}") do
    Admin.load_schema
    Object.const_set(:Copy, Admin.public_send(op))
    record = Copy.new(phone: '1' * 256)
    Admin.table_name = 'admins'
    Admin.load_schema
    [Copy.columns_hash['phone'].limit, listing(Copy), record.valid?, record.errors.details]
  end
  test("copy3 clear original #{op}") do
    User.load_schema
    Object.const_set(:Copy, User.public_send(op))
    User.clear_validators!
    [check(Copy),check(User)]
  end
  test("copy3 unloaded #{op}") do
    Object.const_set(:Copy, User.public_send(op))
    User.table_name = 'admins'
    User.load_schema
    Copy.table_name = 'users'
    [check(Copy),check(User)]
  end
end
