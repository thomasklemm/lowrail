# frozen_string_literal: true

# The README calls of slim-i18n (bench/calls.rb) with the same translations. I18N_LIB or upstream-bench's tree
# names the i18n to load; FALLBACKS=0 leaves Backend::Fallbacks out.
lib = ENV["UPSTREAM_BENCH_TREE"] ? File.join(ENV["UPSTREAM_BENCH_TREE"], "lib") : ENV["I18N_LIB"]
$LOAD_PATH.unshift(File.expand_path(lib)) if lib
require "i18n"
require "i18n/backend/fallbacks"
unless ENV["FALLBACKS"] == "0"
  I18n::Backend::Simple.include(I18n::Backend::Fallbacks)
  I18n.fallbacks = [:en]
end
I18n.enforce_available_locales = true
I18n.backend.store_translations(:en,
  shop: { title: "Shops", hi: "Hello %{name}", items: { one: "one item", other: "%{count} items" } },
  date: { formats: { default: "%Y-%m-%d" }, abbr_day_names: %w[Sun Mon Tue Wed Thu Fri Sat],
          abbr_month_names: [nil, *%w[Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec]] },
  time: { formats: { default: "%a, %d %b %Y" }, am: "am", pm: "pm" })
SHOP_TIME = Time.new(2026, 1, 2)
README_CALLS = {
  't("shop.title")' => -> { I18n.t("shop.title") },
  "t with name:" => -> { I18n.t("shop.hi", name: "x") },
  "t with count:" => -> { I18n.t("shop.items", count: 3) },
  "t with default: [sym, str]" => -> { I18n.t("shop.none", default: [:"shop.no", "Name"]) },
  "l(time)" => -> { I18n.l(SHOP_TIME) },
}.freeze
