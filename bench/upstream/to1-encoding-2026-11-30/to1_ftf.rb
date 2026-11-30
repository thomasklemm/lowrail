# frozen_string_literal: true
# TO1, form builder text fields of several output lengths: the tag's String grows in capacity steps from "<input",
# so the cost or saving depends on the length of the finished tag.
require "active_support"
require "active_support/core_ext"
require "active_model"
require "action_view"

class Post
  include ActiveModel::Model
  include ActiveModel::Attributes
  attribute :title, :string
end

ActionView::Helpers::FormTagHelper.default_enforce_utf8 = false
view = ActionView::Base.with_empty_template_cache.with_view_paths([])
builders = { nil => nil, "Hello" => nil, "Hello world" => nil, "Writing tag attributes in Rails" => nil }
builders.each_key { |t| builders[t] = ActionView::Helpers::FormBuilder.new(:post, Post.new(title: t), view, {}) }

UpstreamBench.report("f.text_field, no value") { builders[nil].text_field(:title) }
UpstreamBench.report("f.text_field, 5 chars") { builders["Hello"].text_field(:title) }
UpstreamBench.report("f.text_field, 11 chars") { builders["Hello world"].text_field(:title) }
UpstreamBench.report("f.text_field, 31 chars") { builders["Writing tag attributes in Rails"].text_field(:title) }
UpstreamBench.report("f.text_field, 5 chars, 3 options") do
  builders["Hello"].text_field(:title, class: "input", placeholder: "Title", autocomplete: "off")
end
