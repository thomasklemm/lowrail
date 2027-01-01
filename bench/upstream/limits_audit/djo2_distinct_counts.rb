require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define { create_table(:authors); create_table(:posts){|t| t.integer :author_id,:position}; create_table(:comments){|t| t.integer :post_id; t.string :body}; create_table(:links){|t| t.integer :author_id,:comment_id,:position} }
class Author < ActiveRecord::Base
  has_many :posts, ->{order(:position)}; has_many :links, ->{order(:position)}
  {j:{},d:{disable_joins: true}}.each{|n,o| has_many n, through: :posts, source: :comments, **o; has_many :"#{n}r", through: :links, source: :comment, **o; has_many :"#{n}s", ->{limit(2)}, through: :posts, source: :comments, **o }
end
class Link < ActiveRecord::Base; belongs_to :comment; end
class Post < ActiveRecord::Base; has_many :comments; end
class Comment < ActiveRecord::Base; belongs_to :post; end
ops={}
mods={""=>->r{r},"limit1"=>->r{r.limit(1)},"limit2"=>->r{r.limit(2)},"offset1"=>->r{r.offset(1)},"offset2"=>->r{r.offset(2)},"offset1.limit1"=>->r{r.offset(1).limit(1)}}
sels={""=>->r{r},"select body"=>->r{r.select(:body)},"select id,body"=>->r{r.select(:id,:body)},"eager"=>->r{r.eager_load(:post)}}
ends={"count"=>->r{r.count},"count(:all)"=>->r{r.count(:all)},"count(:body)"=>->r{r.count(:body)},"count(:id)"=>->r{r.count(:id)},"one?"=>->r{r.one?},"many?"=>->r{r.many?},"async"=>->r{r.async_count.value}}
sels.each{|s,sf| mods.each{|m,mf| ends.each{|e,ef| [true,false].each{|di| ops["#{s}|#{di ? 'distinct':''}|#{m}|#{e}"]=->r{x=sf.(r); x=x.distinct if di; ef.(mf.(x))}}}}}
bad=0;tot=0
[[nil,"x","y"],["x","x","y"],["y","x","x"],["x",nil,nil,"y"]].each{|bodies|
  a=Author.create!; n=bodies.size
  cs=bodies.each_with_index.map{|b,i| [i, Post.create!(author_id:a.id,position:i),b]}.reverse.map{|i,p,b| [i,p.comments.create!(body:b)]}.sort_by(&:first).map(&:last)
  (cs+[cs[0]]).each_with_index{|c,i| Link.create!(author_id:a.id,comment_id:c.id,position:i)}
  {"plain"=>[:j,:d],"repeat"=>[:jr,:dr],"scoped"=>[:js,:ds]}.each{|k,(j,d)| ops.each{|name,f| tot+=1
    x,y=[j,d].map{|n| begin f.(Author.find(a.id).public_send(n)) rescue "#{$!.class}" end}
    (bad+=1; puts "#{bodies.inspect} #{k} #{name}: joined=#{x} dj=#{y}") if x!=y }}}
puts "TOTAL #{bad} of #{tot}"
