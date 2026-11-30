# frozen_string_literal: true

require "minitest/autorun"
require "rubydex"
require "rubydex_rails"

class RubydexRailsTest < Minitest::Test
  APP = File.expand_path("fixtures/app", __dir__)

  def test_rails_conventions_are_used_and_the_rest_stays_dead
    graph = Rubydex::Graph.new
    graph.index_all(Dir.glob("**/*.rb", base: APP).map { File.join(APP, _1) })
    graph.resolve
    RubydexRails.documents(graph, APP).each { |uri, source| graph.index_source(uri, source, "ruby") }
    graph.resolve

    dead = graph.dead_code_candidates.map(&:name).sort
    assert_equal(%w[Admin::Note ApplicationCable ApplicationCable::Channel Comment Leftover OrphanPolicy OrphansController Post Subject], dead)
  end

  def test_rules_name_their_constants
    graph = Rubydex::Graph.new
    graph.index_all(Dir.glob("**/*.rb", base: APP).map { File.join(APP, _1) })
    graph.resolve
    rules = RubydexRails.entry_points(graph, APP)

    assert_equal(%w[Admin::Comment Person Writer], rules["associations"])
    assert_equal(%w[Admin::UsersController Api::StatusController Billing::InvoicesController PostsController SessionsController], rules["routes"])
    assert_equal(%w[InvoiceTest PostTest TestParser], rules["tests"])
    assert_equal(%w[PostPolicy PostPolicy::Scope], rules["companions"])
    assert_equal(%w[SlugValidator], rules["validators"])
    assert_equal(%w[Badge Badge::ROOT], rules["templates"])
  end
end
