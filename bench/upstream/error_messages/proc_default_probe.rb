# Thermos-sol's R1 probe (EM1 review, T-01a22e5a): a pure Proc at the model's first key that builds its result from
# :default. BASE_RB and HEAD_RB name the two error.rb files.
#   BASE_RB=... HEAD_RB=... I18N=1.15.2 ruby -Iactivesupport/lib -Iactivemodel/lib proc_default_probe.rb
gem "i18n", ENV.fetch("I18N", "1.15.2")
require "active_support/all"
require "active_model"

[:base, :head].each do |side|
  path = side == :base ? ENV.fetch("BASE_RB") : ENV.fetch("HEAD_RB")
  src = File.read(path)[/^    def self\.generate_message\(.*?\n    end\n/m]
  ActiveModel::Error.singleton_class.class_eval(src.sub("def self.generate_message", "def generate_message_#{side}"))
end
class Article
  include ActiveModel::Model
  attr_accessor :title
end
I18n.enforce_available_locales = false
I18n.load_path = []
I18n.locale = :en
generic_key = :"errors.messages.custom"
factories = {
  Simple: -> { I18n::Backend::Simple.new },
  Fallbacks: -> { Class.new(I18n::Backend::Simple) { include I18n::Backend::Fallbacks }.new },
  Chain: -> { I18n::Backend::Chain.new(I18n::Backend::Simple.new, I18n::Backend::Simple.new) }
}
puts RUBY_DESCRIPTION
puts "i18n #{I18n::VERSION}"
factories.each do |name, factory|
  [:value, :exception].each do |kind|
    [:base, :head].each do |side|
      I18n.backend = factory.call
      I18n.fallbacks = I18n::Locale::Fallbacks.new(:en)
      proc_value = ->(_object, **options) do
        keys = Array(options[:default])
        next nil unless keys.include?(generic_key)
        raise ArgumentError, "expected model defaults" if kind == :exception && keys.first.to_s.start_with?("errors.")
        "fallback through #{keys.first}"
      end
      store = I18n.backend.respond_to?(:backends) ? I18n.backend.backends.last : I18n.backend
      store.store_translations(:en, activemodel: {errors: {models: {article: {attributes: {title: {custom: proc_value}}}}}})
      ActiveModel::Error.singleton_class.alias_method(:generate_message, :"generate_message_#{side}")
      begin
        error = Article.new.errors.add(:title, :custom)
        p [name, kind, side, error.message]
      rescue => e
        p [name, kind, side, e.class.name, e.message]
      end
    end
  end
end
