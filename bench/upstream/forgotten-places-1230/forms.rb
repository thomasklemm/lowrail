# frozen_string_literal: true

require "action_controller"
require "action_view"
require "active_model"

class Post
  include ActiveModel::Model
  attr_accessor :id, :title
  def persisted? = !id.nil?
end

view = ActionView::Base.empty
post = Post.new(id: 42, title: "<post>")
ActionView::Helpers::FormHelper.form_with_generates_remote_forms = false

if defined?(UpstreamBench)
  UpstreamBench.report("edit") { view.form_for(post, url: "/posts/42") { |f| f.text_field(:title) } }
  UpstreamBench.report("remote") { view.form_for(post, url: "/posts/42", remote: true, html: { class: "post" }) { |f| f.text_field(:title) } }
  UpstreamBench.report("symbol") { view.form_for(:post, url: "/posts", html: { remote: true }) { |f| f.text_field(:title) } }
  UpstreamBench.report("form_with") { view.form_with(model: post, url: "/posts/42", html: { remote: true }) { |f| f.text_field(:title) } }
else
  [post, Post.new, :post, "post", [post]].product(
    [{}, { namespace: "foo", remote: true }, { as: :entry, remote: false, authenticity_token: false }],
    [{}, { remote: true }, { class: "<cls>", id: false }, { remote: false, method: :put },
     { remote: true }.with_indifferent_access, Hash.new(true), { "remote" => true }]
  ).each_with_index do |(record, options, html), i|
    opts = options.merge(url: "/posts", html: html.dup)
    2.times do |n|
      output = view.form_for(record, opts) { |f| f.text_field(:title) }
      p [i, n, output, output.html_safe?]
    rescue StandardError => e
      p [i, n, e.class]
    end
  end
end
