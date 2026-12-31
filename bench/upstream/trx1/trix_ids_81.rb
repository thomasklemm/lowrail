require "nokogiri"
require "active_model"; require "action_view"; require "action_controller"
require "/tmp/rel-81/actiontext/app/helpers/action_text/tag_helper.rb"
puts "Action View #{ActionView.version}, helper from #{ActionText::TagHelper.instance_method(:rich_textarea_tag).source_location[0]}"
class Message
  include ActiveModel::Model
  attr_accessor :id, :content
  def persisted? = !!id
  def to_key = id && [id]
end
V = Class.new(ActionView::Base.with_empty_template_cache) do
  include ActionText::TagHelper
  def main_app = Class.new { def rails_direct_uploads_url(*) = "/d"; def rails_service_blob_url(*) = "/b" }.new
  def protect_against_forgery? = false
end
v = V.new(ActionView::LookupContext.new([]), {}, nil)
a, b = Message.new(id: 1), Message.new(id: 2)
{ "two saved" => [a, b], "two new" => [Message.new, Message.new], "same saved twice" => [a, a] }.each do |n, r|
  html = r.map { |m| v.form_with(model: m, scope: :message, url: "/m") { |f| f.rich_textarea :content } }.join
  doc = Nokogiri::HTML5.fragment(html)
  ids = doc.css("input[name='message[content]']").map { |x| x["id"] }
  raise "editor/input mismatch" unless ids.size == 2 && ids == doc.css("trix-editor").map { |x| x["input"] }
  puts "#{n}: #{ids.uniq.size == ids.size ? "unique" : "DUPLICATE"} #{ids.inspect}"
end
