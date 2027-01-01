require "i18n"
B = I18n.backend
def s(n) = puts("#{n}: " + (yield.inspect rescue "#{$!.class}: #{$!.message}"))
B.store_translations(:"123", hello: "Hello"); B.store_translations(:en, a: "x", bad: "\xFF".dup.force_encoding("UTF-8"))
s("numeric locale"){ I18n.t(:hello, locale: :"123", default: "missing") }
s("numeric locale + Fallbacks n/a; translations keys"){ B.send(:translations).keys }
I18n.enforce_available_locales = false
s("unknown exists?"){ I18n.exists?(:x, :fr) }
1000.times { |i| I18n.t(:x, locale: :"u#{i}", default: "d") }
s("locale hashes after 1000 unknown locales"){ B.send(:translations).size }
s("available_locales"){ I18n.available_locales.size }
s("dot key"){ I18n.t(".", locale: :es, default: "none") }
s("invalid UTF-8"){ I18n.t(:bad) }
s("invalid UTF-8 interp"){ I18n.t(:bad, name: 1) }
s("interpolate(nil,nil)"){ I18n.interpolate(nil, nil) }
s("to_s"){ [:en.to_s.frozen?, :en.to_s.equal?(:en.to_s)] }
