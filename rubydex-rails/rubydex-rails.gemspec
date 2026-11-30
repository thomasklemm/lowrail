# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name = "rubydex-rails"
  spec.version = "0.1.0"
  spec.authors = ["Thomas Klemm"]
  spec.email = ["github@tklemm.eu"]
  spec.summary = "Rails conventions for rubydex dead code detection, without booting the app"
  spec.homepage = "https://github.com/thomasklemm/lowrail/tree/main/rubydex-rails"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"
  spec.files = Dir["lib/**/*.rb", "exe/*", "README.md"]
  spec.bindir = "exe"
  spec.executables = ["rubydex-rails"]
  spec.add_dependency("activesupport", ">= 7.0")
  spec.add_dependency("prism", ">= 1.0")
  spec.add_dependency("rubydex", ">= 0.4.4")
end
