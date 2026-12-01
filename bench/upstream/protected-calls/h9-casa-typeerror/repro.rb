# Rails' insert chain on PostgreSQL: a method with optional positionals and a keyword calls zsuper `super`, which
# reaches a `(...)` method that calls zsuper `super` again.
module BaseStatements
  def insert(arel, name = nil, pk = nil, id_value = nil, sequence_name = nil, binds = [], returning: nil)
    [arel, name, pk, id_value, sequence_name, binds, returning]
  end
end
module QueryCache
  def insert(...)
    super
  end
end
class AbstractAdapter
  include BaseStatements
  include QueryCache
end
module PgStatements
  def insert(arel, name = nil, pk = nil, id_value = nil, sequence_name = nil, binds = [], returning: nil)
    sequence_name, pk = [sequence_name, pk]
    super
  end
end
class PgAdapter < AbstractAdapter
  include PgStatements
end
a = PgAdapter.new
expected = [:im, "X Create", nil, nil, nil, [], "id"]
20.times do |i|
  got = a.insert(:im, "X Create", returning: "id")
  raise "iteration #{i}: #{got.inspect}" unless got == expected
end
puts "ok"
