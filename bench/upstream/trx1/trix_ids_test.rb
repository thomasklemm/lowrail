require "test_helper"
class TrixIdsProbe < ActionView::TestCase
  tests ActionText::TagHelper
  def ids(records)
    out = records.map { |m| form_with(model: m, scope: :message, url: "/messages") { |f| f.rich_textarea :content } }.join
    Nokogiri::HTML5.fragment(out).css("input[name='message[content]']").pluck("id")
  end
  test "ids" do
    a = messages(:hello_alice); b = messages(:hello_world)
    { "two saved" => [a, b], "two new" => [Message.new, Message.new], "same saved twice" => [a, a], "no model twice" => [nil, nil] }.each do |n, r|
      i = ids(r); puts "PROBE #{n}: #{i.uniq.size == i.size ? "unique" : "DUPLICATE"} #{i.inspect}"
    rescue => e
      puts "PROBE #{n}: #{e.class} #{e.message[0, 120]}"
    end
  end
end
