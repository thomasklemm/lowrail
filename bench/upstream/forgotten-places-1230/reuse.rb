# frozen_string_literal: true

require "action_controller"
require "action_dispatch/middleware/flash"
require "action_view"
require "active_model"
require "rack/mock"

view = ActionView::Base.empty
form = ActionView::Helpers::FormBuilder.new(:post, nil, view, {})
def check(name, options)
  frozen_options = options.dup.freeze
  first = yield options
  second = yield options
  p [name, first, second] unless first == second
  yield frozen_options
rescue FrozenError => error
  p [name, error.backtrace.first]
end

check(:time_tag, { format: "%Y" }) { |opts| view.time_tag(Date.new(2024, 5, 2), opts) }
ActionView::Helpers::FormHelper.form_with_generates_remote_forms = false
check(:form_with, { remote: true }) { |opts| view.form_with(url: "/posts", html: opts) { "" } }
check(:form_for, { url: "/posts", remote: true }) { |opts| view.form_for(:post, opts) { "" } }
check(:button, { formmethod: :delete }) { |opts| form.button("Remove", opts) }
check(:fields_for, { namespace: "main" }) { |opts| form.fields_for(:comment, opts) { |f| f.text_field(:title) } }

class Post
  include ActiveModel::Model
  attr_accessor :id
  def persisted? = true
end

shared = { url: "/posts" }
[1, 2].each do |id|
  [shared, { url: "/posts" }].each do |opts|
    puts view.form_for(Post.new(id: id), opts) { "" }[/id=".*?"/]
  end
end

class RedirectsController < ActionController::Base
  OPTIONS = { status: :see_other, notice: "Updated" }
  def index
    redirect_to("/posts", OPTIONS)
    response.headers["x-notice"] = flash[:notice].to_s
  end
end

app = Rack::MockRequest.new(RedirectsController.action(:index))
2.times do
  response = app.get("/")
  p [response.status, response["x-notice"]]
end
