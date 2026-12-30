require "action_view"
H = Class.new(ActionView::Base) { def self.name = "H" }.with_empty_template_cache.empty
def t(src) = puts("#{src}\n    #{H.instance_eval(src) rescue "#{$!.class}: #{$!.message.lines.first.strip}"}")
t 'tag.p("Hello ") { tag.b("World") }'
t 'tag.p("1 < 2 ") { tag.b("true") }'
t 'tag.p("<i>") { "<b>" }'
t 'tag.p("Hello ".html_safe) { tag.b("World") }'
t 'tag.p("<i>a</i>", escape: false) { tag.b("true") }'
t 'tag.p("a") { "".html_safe.tap { |b| b.sub!("", "<b>") } }'
t 'tag.p("a") { nil }'
t 'tag.p(1) { nil }'
t 'tag.p(1) { "a" }'
t 'tag.p(nil) { "a" }'
t 'tag.p("a")'
t 'content_tag(:p, "a") { tag.b("World") }'
