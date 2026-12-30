# Hidden input ids by kind of form. Run from TREE/actiontext with -Ilib:test
require "test_helper"; Minitest.singleton_class.define_method(:autorun) {}; $stdout.sync = true
class ApplicationController < ActionController::Base; end unless defined?(ApplicationController)
class Plain; attr_accessor :content; end
class OnlyModel < Struct.new(:to_model); def content = "x"; end
class KeyOnly; include ActiveModel::Conversion; def id = 7; def content = "x"; end
class FormObject; include ActiveModel::Model; attr_accessor :content, :id; def persisted? = !!id; end
Message.where(id: [101, 102]).delete_all; a = Message.create!(id: 101, subject: "a"); b = Message.create!(id: 102, subject: "b")
{ "two saved" => "<% [a, b].each { |m| %><%= fields(:message, model: m) { |f| f.rich_textarea :content } %><% } %>",
  "two without model" => "<% 2.times { %><%= fields(:message) { |f| f.rich_textarea :content } %><% } %>",
  "new" => "<%= fields(:message, model: Message.new) { |f| f.rich_textarea :content } %>",
  "id: nil, two attributes" => "<%= fields(:message, model: a) { |f| f.rich_textarea(:content, id: nil) + f.rich_textarea(:body, id: nil) } %>",
  "plain object" => "<%= fields(:message, model: Plain.new) { |f| f.rich_textarea(:content, value: 'x') } %>",
  "decorator with to_model" => "<%= fields(:message, model: OnlyModel.new(a)) { |f| f.rich_textarea :content } %>",
  "SimpleDelegator" => "<%= fields(:message, model: SimpleDelegator.new(a)) { |f| f.rich_textarea :content } %>",
  "form object, saved and new" => "<%= [FormObject.new(id: 7), FormObject.new].map { |o| fields(:message, model: o) { |f| f.rich_textarea :content } }.join.html_safe %>",
  "to_key without model_name" => "<%= fields(:message, model: KeyOnly.new) { |f| f.rich_textarea :content } %>",
  "input: given" => "<%= fields(:message, model: a) { |f| f.rich_textarea(:content, input: 'picked') } %>",
  "tag, id: given" => "<%= rich_textarea_tag('content', 'x', id: 'custom') + rich_textarea_tag('content', 'x', id: 'custom2') %>",
}.each { |k, erb| puts "#{k}\t#{(ApplicationController.renderer.render(inline: erb, locals: { a: a, b: b }).scan(/<input[^>]*id="([^"]*)"/).flatten.join(", ") rescue "#{$!.class}: #{$!.message.lines.first.strip}"[0, 90])}" }
exit!(0)
