require_relative "ar_base"; lite!; ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define { create_table(:us){|x| x.string :name}; create_table(:accts){|x| x.integer :u_id}; create_table(:orgs){|x| x.integer :acct_id;x.string :name}; create_table(:projs){|x| x.integer :org_id; x.string :name} }
class U < ActiveRecord::Base; self.table_name="us"; has_one :acct,foreign_key: :u_id; has_one :org, through: :acct; has_many :projs, through: :org; end
class Acct < ActiveRecord::Base; self.table_name="accts"; has_one :org; end
class Org < ActiveRecord::Base; self.table_name="orgs"; has_many :projs; end
class Proj < ActiveRecord::Base; self.table_name="projs"; end
{none: ->(u){}, size: ->(u){u.projs.size}, any: ->(u){u.projs.any?}, empty: ->(u){u.projs.empty?}, ids: ->(u){u.proj_ids}, to_a: ->(u){u.projs.to_a}, org: ->(u){u.org}}.each{|n,pr|
 t("nested #{n}"){ u=U.new; pr.(u); u.save!; ac=Acct.create!(u_id:u.id); o=Org.create!(acct_id:ac.id); Proj.create!(org_id:o.id); [u.acct&.id.class, u.org&.id.class, u.projs.to_a.size] } }
ActiveRecord::Schema.define { create_table(:pp){|x| x.string :name}; create_table(:cc){|x| x.integer :post_id}; create_table(:rr){|x| x.integer :post_id; x.string :n} }
class Po < ActiveRecord::Base; self.table_name="pp"; has_many :rs, class_name:"Re", foreign_key: :post_id; end
class Re < ActiveRecord::Base; self.table_name="rr"; end
class Co < ActiveRecord::Base; self.table_name="cc"; belongs_to :post, class_name:"Po", optional:true; has_many :rs, through: :post; end
p1=Po.create!; p2=Po.create!; Re.create!(post_id:p1.id,n:"one"); Re.create!(post_id:p2.id,n:"two")
[:to_a,:size,:none].each{|m| t("stale belongs_to nil after #{m}"){ c=Co.create!(post:p1); c.rs.public_send(m) ; c.post=nil; [c.r_ids, c.rs.map(&:n), c.rs.size] rescue c.rs.map(&:n) }
t("stale belongs_to changed after #{m}"){ c=Co.create!(post:p1); c.rs.public_send(m); c.post=p2; [c.rs.map(&:n), c.rs.size, c.rs.ids==[p2.rs.first.id]] } }
