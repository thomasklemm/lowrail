require "active_model"; require "active_record"
J = ActiveModel::Serializers::JSON; A = ActiveModel::AttributeAssignment
def k(*inc, &b) = Class.new { inc.each { |m| include m }; include J; attr_accessor :name, :log; class_eval(&b) if b }
cases = {
 "plain attributes=" => k { def attributes=(h); self.name = "w:#{h["name"]}"; end },
 "plain private attributes=" => k { def attributes=(h); self.name = "w:#{h["name"]}"; end; private :attributes= },
 "plain assign_attributes only" => k { def assign_attributes(h) = self.name = "a:#{h["name"]}" },
 "AM::Model" => k(ActiveModel::Model),
 "AM::Model, own attributes=" => k(ActiveModel::Model) { def attributes=(h); self.name = "w:#{h["name"]}"; end },
 "AM::Model, own assign_attributes" => k(ActiveModel::Model) { def assign_attributes(h) = self.name = "a:#{h["name"]}" },
 "AM::Model, both" => k(ActiveModel::Model) { def attributes=(h); self.name = "w:#{h["name"]}"; end; def assign_attributes(h) = self.name = "a:#{h["name"]}" },
 "AM::Model, own writer in module" => k(ActiveModel::Model, Module.new { def attributes=(h); self.name = "w:#{h["name"]}"; end }),
 "AM::Model, private own attributes=" => k(ActiveModel::Model) { def attributes=(h); self.name = "w:#{h["name"]}"; end; private :attributes= },
 "AM::Model, attributes= made private" => k(ActiveModel::Model) { private :attributes= },
 "AM::Model, undef attributes=" => k(ActiveModel::Model) { undef_method :attributes= },
 "AM::Model, re-aliased" => k(ActiveModel::Model) { def assign_attributes(h) = self.name = "a:#{h["name"]}"; alias attributes= assign_attributes },
 "plain method_missing assign" => k { def respond_to_missing?(n, p = false) = n == :assign_attributes || super; def method_missing(n, *a) = n == :assign_attributes ? self.name = "mm:#{a[0]["name"]}" : super },
 "plain method_missing attributes=" => k { def respond_to_missing?(n, p = false) = n == :attributes= || super; def method_missing(n, *a) = n == :attributes= ? self.name = "mm:#{a[0]["name"]}" : super },
 "neither" => k,
 "attribute public_method" => k(ActiveModel::Model) { attr_accessor :public_method },
 "AM::Attributes" => Class.new { include ActiveModel::Model, ActiveModel::Attributes, J; attribute :name },
}
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection.create_table(:ts) { |t| t.string :name }
T = Class.new(ActiveRecord::Base) { self.table_name = "ts" }
cases["AR"] = T
cases["AR, own attributes="] = Class.new(T) { def attributes=(h); super(h.transform_values { |v| "w:#{v}" }); end }
cases["AR, own assign_attributes"] = Class.new(T) { def assign_attributes(h) = super(h.transform_values { "a:#{_1}" }) }
cases["AR, both"] = Class.new(T) { def attributes=(h); super(h.transform_values { |v| "w:#{v}" }); end; def assign_attributes(h) = super(h.transform_values { "a:#{_1}" }) }
cases.each { |n, c| puts "#{n.ljust(38)}#{(c.new.from_json('{"name":"B"}').name.inspect rescue $!.class.name)}" }
