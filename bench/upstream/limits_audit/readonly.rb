require_relative "ar_base"; lite!
ActiveRecord.raise_on_assign_to_attr_readonly = true if ActiveRecord.respond_to?(:raise_on_assign_to_attr_readonly=)
ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define { create_table(:posts){|x| x.string :title; x.integer :n, default: 0; x.timestamps}; create_table(:notes){|x| x.string :title; x.integer :n, default: 0; x.timestamps} }
class Post < ActiveRecord::Base; end
r=Post.create!(title:"a")
Post.attr_readonly :title
t("loaded model, old record writer"){ r.title="b"; r.save!; [r.title, Post.find(r.id).title] }
t("loaded model, found record writer"){ x=Post.find(r.id); x.title="b"; x.save!; [x.title, Post.find(r.id).title] }
t("update"){ x=Post.find(r.id); x.update!(title:"c"); [x.title,Post.find(r.id).title] }
t("[]="){ x=Post.find(r.id); x[:title]="c"; x.title }
t("after new"){ Post.new; x=Post.find(r.id); x.title="d"; x.title }
class P2 < ActiveRecord::Base; self.table_name="posts"; define_attribute_method :title; attr_readonly :title; end
t("RDO1"){ x=P2.find(r.id); x.title="b"; x.save!; [x.title, P2.find(r.id).title] }
class N < ActiveRecord::Base; self.table_name="notes"; attr_readonly :updated_at; end
n=N.create!(title:"a")
%i[increment! decrement!].each{|m| t("#{m} touch readonly updated_at"){ n.public_send(m,:n,1,touch:true); [n.n,N.find(n.id).n] }; t(" db after"){N.find(n.id).n} }
t("touch"){ n.touch }
t("update other col"){ n.update!(title:"z"); n.reload.title }
class N3 < ActiveRecord::Base; self.table_name="notes"; attr_readonly :n; end
m=N3.create!(title:"q"); t("increment! readonly counter"){ m.increment!(:n); [m.n,N3.find(m.id).n]}
