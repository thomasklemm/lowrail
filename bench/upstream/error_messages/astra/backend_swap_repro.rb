gem "i18n", ENV.fetch("I18N", "1.15.2")
require "active_support/all"
require "active_model"

class Article
  include ActiveModel::Model
  attr_accessor :title
end

first = :"activemodel.errors.models.article.attributes.title.custom"
scoped_defaults = [:"activemodel.errors.models.article.custom", :"activemodel.errors.messages.custom"]
old_backend = -> do
  I18n::Backend::Simple.new.tap do |backend|
    backend.store_translations(:en, errors: { messages: { custom: "old generic" } })
  end
end
new_backend = -> do
  I18n::Backend::Simple.new.tap do |backend|
    backend.store_translations(:en,
      activemodel: { errors: { models: { article: { custom: "new scoped" } } } },
      errors: { messages: { custom: "new generic" } })
  end
end

[:base, :head].each do |side|
  pid = fork do
    file = side == :base ? ENV.fetch("BASE_RB") : ENV.fetch("HEAD_RB")
    source = File.read(file)[/^    def self\.generate_message\(.*?\n    end\n/m]
    ActiveModel::Error.class_eval(source)
    I18n.load_path = []
    I18n.enforce_available_locales = false
    I18n.locale = :en
    I18n.backend = old_backend.call
    reached = Queue.new
    release = Queue.new
    paused = false
    I18n.singleton_class.prepend(Module.new do
      define_method(:translate) do |key = nil, **options|
        scoped = !paused && key == first && options[:default] == scoped_defaults
        begin
          super(key, **options)
        ensure
          if scoped
            paused = true
            reached << true
            release.pop
          end
        end
      end
    end)
    worker = Thread.new { Article.new.errors.add(:title, :custom).message }
    reached.pop
    I18n.backend = new_backend.call
    release << true
    result = worker.value
    expected = side == :base ? "new scoped" : "new generic"
    raise "Unexpected #{side}: #{result}" unless result == expected
    puts "#{side}: #{result.inspect}"
    STDOUT.flush
    exit! 0
  end
  Process.wait(pid)
  raise "reproduction failed" unless $?.success?
end
