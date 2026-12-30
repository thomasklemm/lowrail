require "active_model"
J = '{"Name":"Bob","name":"bob"}'
M = [ActiveModel::Model, ActiveModel::Serializers::JSON]
def c(sup = Object, *mods, &b) = Class.new(sup) { mods.each { |m| include m }; attr_accessor :name, :log; def self.name = "C"; class_eval(&b) if b }
def r(n, k, j = '{"name":"bob"}') = puts("#{n}: #{(o = k.is_a?(Class) ? k.new : k; o.from_json(j); [o.name, o.log]) rescue "#{$!.class}: #{$!.message.lines.first.strip[0, 90]}"}")
S = proc { def attributes=(h); self.log = "set"; self.name = h["name"]; end }
A = proc { def assign_attributes(h) = (self.log = "assign"; super(h.slice("name"))) }
r "default", c(Object, *M)
r "setter", c(Object, *M, &S)
r "assign", c(Object, *M, &A)
r "both", c(Object, *M) { class_eval(&S); class_eval(&A) }
r "method attr", c(Object, *M) { attr_accessor :method }
r "typed method attr", c(Object, *M, ActiveModel::Attributes) { attribute :method, :string }
b = c(Object, *M) { alias_method :attributes=, :assign_attributes }
r "inherited alias + child assign", c(b, &A)
r "super setter + child assign", c(c(Object, *M, &S), &A)
r "json only setter", c(Object, M[1], &S)
r "json only assign", c(Object, M[1]) { def assign_attributes(h) = self.name = h["name"] }
r "json only none", c(Object, M[1])
r "private setter", c(Object, *M) { class_eval(&S); private :attributes= }
r "private assign", c(Object, *M) { class_eval(&A); private :assign_attributes }
r "mm setter", c(Object, M[1]) { def method_missing(n, *a) = n == :attributes= ? self.name = a[0]["name"] : super }
r "mm assign", c(Object, M[1]) { def respond_to_missing?(n, p = false) = n == :assign_attributes || super; def method_missing(n, *a) = n == :assign_attributes ? self.name = a[0]["name"] : super }
r "undef assign", c(Object, *M) { undef_method :assign_attributes }
o = c(Object, *M).new; def o.assign_attributes(h) = (self.log = "single"; super); r "singleton assign", o
o = c(Object, *M).new; def o.attributes=(h); self.log = "single"; self.name = 1; end; r "singleton setter", o
r "module assign", c(Object, *M, Module.new { def assign_attributes(h) = (self.log = "mod"; super) })
r "prepended setter", c(Object, *M) { prepend Module.new { def attributes=(h); self.log = "pre"; super; end } }
