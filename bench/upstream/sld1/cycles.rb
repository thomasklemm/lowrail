# Staged orderings. TREE=.. ruby cycles.rb CASE ; no args: list of cases. STACK=n prints stacks of stuck threads.
require_relative "common"
sqlite; C = ActiveRecord::Base.lease_connection; users
C.create_table(:posts) { |t| t.string :type; t.string :title }
AR = ActiveRecord::Base
class App < AR; self.abstract_class = true; end
class User < App; end
class Admin < User; end
class Customer < User; end
class Super < Admin; end
def stopped(t) = (Thread.pass until t.stop?; sleep 0.05)
# While `k` loads (its monitor is held), start `work`, wait until it blocks or ends, then raise once.
def fail_while(k, &work)
  t = nil
  k.define_singleton_method(:type_for_column) do |c|
    if equal?(k) && !t
      t = Thread.new(&work); stopped(t); raise "load failed"
    end
    super(c)
  end
  t1 = Thread.new { k.column_names rescue $!.message }
  sleep 0.02 until t
  { "failing load of #{k.name}" => t1, "other load" => t }
end
def hook_while(k, work, &hook)
  t = nil
  k.define_singleton_method(:load_schema!) do
    super()
    if equal?(k) && !t
      t = Thread.new(&work); stopped(t); hook.call
    end
  end
  t1 = Thread.new { k.column_names; :ok }
  sleep 0.02 until t || !t1.alive?
  { "load of #{k.name}" => t1, "other" => t }
end
CASES = {
  parent_fails: -> { fail_while(User) { Admin.column_names.size } },
  parent_fails_explicit_pk: -> { User.primary_key = "id"; fail_while(User) { Admin.column_names.size } },
  grandchild: -> { fail_while(User) { Super.column_names.size } },
  middle_fails: -> { User.load_schema; fail_while(Admin) { Super.column_names.size } },
  parent_hook_attribute: -> { hook_while(User, -> { Admin.column_names.size }) { User.attribute :nick, :string } },
  parent_hook_ignored_columns: -> { hook_while(User, -> { Admin.column_names.size }) { User.ignored_columns = ["name"] } },
  # no failure: the child already waits for the parent's load when the parent's hook declares an attribute
  waiting_child_parent_hook: -> {
    t = nil
    User.define_singleton_method(:type_for_column) { |c| (t = Thread.new { Admin.column_names.size }; stopped(t)) if equal?(User) && !t; super(c) }
    User.define_singleton_method(:load_schema!) { super(); attribute :nick, :string if equal?(User) }
    t1 = Thread.new { User.column_names; :ok }; sleep 0.02 until t
    { "load of User" => t1, "load of Admin" => t } },
  # two subclass loads in a row whose parent load fails; the second starts while the first resets
  siblings_fail_in_a_row: -> {
    t2 = nil
    User.define_singleton_method(:type_for_column) { |c| equal?(User) ? raise("load failed") : super(c) }
    Admin.define_singleton_method(:reload_schema_from_cache) { |*a| (t2 = Thread.new { Customer.column_names rescue $!.message }; stopped(t2)) if !t2; super(*a) }
    t1 = Thread.new { Admin.column_names rescue $!.message }; sleep 0.02 until t2
    { "Admin load" => t1, "Customer load" => t2 } },
  # LOCK is held while the parent's load fails and its subclasses are reset; the subclass's hook declares an attribute
  lock_during_reset_child_hook: -> {
    User.primary_key = "id"; t2 = nil; go = Queue.new
    Admin.define_singleton_method(:load_schema!) { super(); (go.pop; attribute :nick, :string) if equal?(Admin) }
    User.define_singleton_method(:load_schema!) { super(); if equal?(User) && !t2; t2 = Thread.new { Admin.column_names.size }; stopped(t2); raise "load failed"; end }
    t1 = Thread.new { User.define_attribute_methods rescue $!.message }; sleep 0.02 until t2; sleep 0.3; go << 1
    { "User.define_attribute_methods" => t1, "load of Admin" => t2 } },
  # the same without a hook in the subclass
  lock_during_reset: -> { t = nil
    User.define_singleton_method(:type_for_column) { |c| (t = Thread.new { Admin.new.name; :ok }; stopped(t); raise "load failed") if equal?(User) && !t; super(c) }
    t1 = Thread.new { User.define_attribute_methods rescue $!.message }; sleep 0.02 until t
    { "User.define_attribute_methods" => t1, "Admin.new" => t } },
  # the load of another family's model runs in a hook; the parent fails there while its subclass loads
  nested_in_unrelated_hook: -> {
    Object.const_set(:Post, Class.new(App)); t = nil
    User.define_singleton_method(:type_for_column) { |c| (t = Thread.new { Admin.column_names.size }; stopped(t); raise "load failed") if equal?(User) && !t; super(c) }
    Post.define_singleton_method(:load_schema!) { super(); User.column_names rescue nil }
    t1 = Thread.new { Post.column_names.size }; sleep 0.02 until t
    { "Post load" => t1, "Admin load" => t } },
  # two families whose hooks load each other's parent, which fails, while subclasses of both load
  two_families_fail: -> {
    Object.const_set(:Post, Class.new(App)); Object.const_set(:Article, Class.new(Post)); b = { Admin => Queue.new, Article => Queue.new }; n = 0
    [User, Post].each { |k| k.primary_key = "id"; k.define_singleton_method(:type_for_column) { |c| raise "load failed" if equal?(k) && (n += 1) < 9; super(c) } }
    { Admin => [Article, Post], Article => [Admin, User] }.each { |k, (o, p)| k.define_singleton_method(:schema_cache) { (Thread.current[:x] = 1; b[k] << 1; b[o].pop; p.column_names rescue nil) if equal?(k) && !Thread.current[:x]; super() } }
    [Admin, Article].to_h { |k| [k.name, Thread.new { k.column_names.size rescue $!.message }] } },
  siblings_both_fail: -> {
    gate = Queue.new; here = Queue.new
    [Admin, Customer].each { |k| k.define_singleton_method(:schema_cache) { (Thread.current[:in] = true; here << 1; gate.pop) if equal?(k) && !Thread.current[:in]; super() } }
    User.define_singleton_method(:type_for_column) { |c| equal?(User) ? (sleep 0.05; raise "load failed") : super(c) }
    t = [Admin, Customer].to_h { |k| ["#{k.name} load", Thread.new { k.column_names rescue $!.message }] }
    d = now + 1; sleep 0.01 until here.size == 2 || now > d # with a shared monitor only one gets here
    gate.close; t },
  abstract_top_fails: -> { fail_while(User) { App.column_names rescue $!.class } },
  abstract_mid_parent_fails: -> { Object.const_set(:Mid, Class.new(User) { self.abstract_class = true }); Object.const_set(:Leaf, Class.new(Mid) { self.table_name = "users" }); fail_while(User) { Leaf.column_names.size } },
  abstract_mid_leaf_fails: -> { Object.const_set(:Mid, Class.new(User) { self.abstract_class = true }); Object.const_set(:Leaf, Class.new(Mid) { self.table_name = "users" }); Object.const_set(:Sub, Class.new(Leaf)); fail_while(Leaf) { Sub.column_names.size } },
  abstract_mid_loads: -> { Object.const_set(:Mid, Class.new(User) { self.abstract_class = true }); fail_while(User) { Mid.column_names.size } },
  abstract_set_late: -> { Object.const_set(:Mid, Class.new(User)); Object.const_set(:Leaf, Class.new(Mid)); Mid.abstract_class = true; fail_while(User) { Leaf.column_names.size } },
  abstract_unset_then_dup: -> { Object.const_set(:Mid, Class.new(User) { self.abstract_class = true }); Object.const_set(:Leaf, Class.new(Mid) { self.table_name = "users" }); Mid.abstract_class = false; Object.const_set(:Copy, Leaf.dup); fail_while(User) { Copy.column_names.size } },
  dup_of_child: -> { Object.const_set(:Copy, Admin.dup); fail_while(User) { Copy.column_names.size } },
  clone_of_child: -> { Object.const_set(:Copy, Admin.clone); fail_while(User) { Copy.column_names.size } },
  child_of_dup: -> { Object.const_set(:UserCopy, User.dup); UserCopy.table_name = "users"; Object.const_set(:CopyAdmin, Class.new(UserCopy)); fail_while(UserCopy) { CopyAdmin.column_names.size } },
  dup_fails_original_child_loads: -> { Object.const_set(:UserCopy, User.dup); UserCopy.table_name = "users"; fail_while(UserCopy) { Admin.column_names.size } },
  # LOCK: a subclass's hook declares an attribute (monitor > LOCK) while another thread generates methods (LOCK > monitor)
  sibling_hook_vs_define: -> { User.load_schema; hook_while(Admin, -> { Customer.define_attribute_methods }) { Admin.attribute :nick, :string } },
  same_model_hook_vs_define: -> { User.load_schema; hook_while(Admin, -> { Admin.define_attribute_methods }) { Admin.attribute :nick, :string } },
  parent_hook_vs_define: -> { hook_while(User, -> { User.define_attribute_methods }) { User.attribute :nick, :string } },
  sibling_hook_vs_new: -> { User.load_schema; hook_while(Admin, -> { Customer.new.name; :ok }) { Admin.attribute :nick, :string } },
  # hooks that use a model of another family
  two_families: -> {
    Object.const_set(:Post, Class.new(App)); Object.const_set(:Article, Class.new(Post)); Object.const_set(:Page, Class.new(Post))
    [User, Post].each(&:load_schema); b = { Admin => Queue.new, Article => Queue.new }
    { Admin => [Article, -> { Page.column_names }], Article => [Admin, -> { Customer.column_names }] }.each do |k, (other, use)|
      k.define_singleton_method(:load_schema!) { super(); b[k] << 1; b[other].pop; use.call }
    end
    [Admin, Article].to_h { |k| [k.name, Thread.new { k.column_names.size }] } },
  # a hook that hands a sibling to another thread and waits for it
  hook_joins_sibling_load: -> { User.load_schema; hook_while(Admin, -> { :none }) { Thread.new { Customer.column_names }.join } },
}
(puts CASES.keys; exit) if ARGV.empty?
t = CASES.fetch(ARGV[0].to_sym).call
exit!(finish(ARGV[0], t, 4) ? 0 : 1)
