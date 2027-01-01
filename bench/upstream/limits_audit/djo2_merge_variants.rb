# Two small ways to keep the picked records when a limited, sorted relation is merged, against the joined association.
require_relative 'djo2_matrix'
module PickFirst
  def merge!(other)
    dj = defined?(ActiveRecord::DisableJoinsAssociationRelation) && other.is_a?(ActiveRecord::DisableJoinsAssociationRelation) && other.send(:limits_in_memory?)
    return super unless dj && ENV['V'] != 'head'
    ids = other.pluck(:id); rest = other.except(:limit, :offset)
    if ENV['V'] == 'override'
      super(rest.where(id: ids))
    else
      super(rest); self.where_clause += model.unscoped.where(id: ids).where_clause; self
    end
  end
end
ActiveRecord::Relation.prepend PickFirst
S = {
 'merge(limit 2)' => ->r{Comment.all.merge(r.limit(2)).to_a},
 'merge(limit 2).delete_all' => ->r{mutate(Comment.all.merge(r.limit(2)),:delete_all)},
 'merge(offset 1)' => ->r{Comment.all.merge(r.offset(1)).to_a},
 'where(id: 1).merge(limit 2)' => ->r{Comment.where(id:1).merge(r.limit(2)).to_a},
 'where(id: 1).merge(limit 2).delete_all' => ->r{mutate(Comment.where(id:1).merge(r.limit(2)),:delete_all)},
 'where(score<4).merge(limit 2)' => ->r{Comment.where('score < 4').merge(r.limit(2)).to_a},
 'where(score<4).merge(limit 2).delete_all' => ->r{mutate(Comment.where('score < 4').merge(r.limit(2)),:delete_all)},
 'merge(limit 2).where(score<4)' => ->r{Comment.all.merge(r.limit(2)).where('score < 4').to_a},
 'merge(limit 2).limit(3)' => ->r{Comment.all.merge(r.limit(2)).limit(3).to_a},
 'self.merge(limit 2)' => ->r{r.merge(r.limit(2)).to_a},
 'merge(where)' => ->r{Comment.all.merge(r.where('score>1')).to_a},
}
puts "--- V=#{ENV['V']}"
S.each{|n,c| j,d=run(c,:j),run(c,:d); puts "%-5s %-42s joined=%-34s dj=%s"%[j==d ? 'ok':'DIFF',n,j,d]}
