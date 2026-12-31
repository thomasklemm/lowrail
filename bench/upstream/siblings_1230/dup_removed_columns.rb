# Copies, and other live records, after a column was only removed. Written by a reviewer of DCA1.
require 'active_record'
ActiveRecord::Base.establish_connection(adapter:'sqlite3', database:':memory:')
db=ActiveRecord::Base.lease_connection
db.create_table(:items){|t| t.integer :qty; t.string :name }
class Item < ActiveRecord::Base;end
class RawItem < Item;attribute :qty,:string;end
Item.create!(qty:7, name:'box')
a=RawItem.first.becomes(Item)
p [:before,a.qty,a[:qty],a.dup.qty]
db.remove_column :items,:qty
Item.reset_column_information
b=a.dup
p [:after,a.qty,a[:qty],b.qty,b[:qty],b.attributes]
class RawSecond < ActiveRecord::Base; self.table_name='seconds'; attribute :info, :string; end
class Second < ActiveRecord::Base;end
db.create_table(:seconds){|t| t.json :info; t.string :name }
Second.create!(info:{'x'=>1},name:'box')
a=RawSecond.first.becomes(Second)
a.info['extra']=2
p [:before,a.info,a.dup.info]
db.remove_column :seconds,:info
Second.reset_column_information
b=a.dup
p [:after,a.info,b.info,b.attributes]
db.create_table(:things){|t| t.string :foo;t.string :bar }
class Thing < ActiveRecord::Base
  def foo; super; end
end
Thing.create!(foo:'the data',bar:'other')
x,y=Thing.first,Thing.first
partial=Thing.select(:id,:bar).first
db.remove_column :things,:foo
Thing.reset_column_information
def test(x)
  x.foo
rescue => e
  e.class.name
end
p [:before,test(x),test(y),test(partial)]
z=x.dup
p [:after,test(x),test(y),test(partial),test(z),z[:foo]]
Thing.new
p [:new,test(x),test(y),test(partial),test(z),z[:foo]]
