require "active_support/all"
require "active_model"
class Article
  include ActiveModel::Model
  attr_accessor :title
  validates :title, presence: true
end
I18n.backend.store_translations(:en, activemodel: { errors: { models: { article: { attributes: { title: { blank: "needs a title" } } } } } })
a = Article.new; a.valid?
e = a.errors.objects.first
p e.message
1000.times { e.message }
GC.disable
x = GC.stat(:total_allocated_objects); 1000.times { e.message }; y = GC.stat(:total_allocated_objects)
t = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID); 20000.times { e.message }; el = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID) - t
printf "objects/call %.1f  %.2f us\n", (y - x) / 1000.0, el * 1e6 / 20000
