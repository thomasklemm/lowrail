# frozen_string_literal: true

require "minitest/autorun"
require "rubydex"
require "rubydex_rails"

class RubydexRailsTest < Minitest::Test
  APP = File.expand_path("fixtures/app", __dir__)

  def setup = build

  def build(skip: nil)
    @graph = Rubydex::Graph.new
    @graph.index_all(Dir.glob("**/*.rb", base: APP).reject { _1 == skip }.map { File.join(APP, _1) })
    yield @graph if block_given?
    @graph.resolve
    @rules = RubydexRails.apply(@graph, APP)
  end

  def test_rails_conventions_are_used_and_the_rest_stays_dead
    assert_equal(
      %w[
        Admin::Note ApplicationCable ApplicationCable::Channel Comment CreatePost::UNUSED Leftover OrphanPolicy
        OrphansController Post Report Report::Result Subject
      ],
      @graph.dead_code_candidates.map(&:name).sort,
    )
  end

  def test_rules_name_their_constants
    assert_equal(%w[Admin::Comment Person Writer], @rules["associations"])
    assert_equal(
      %w[Admin::UsersController Api::StatusController Billing::InvoicesController PostsController SessionsController],
      @rules["routes"],
    )
    assert_equal(%w[InvoiceTest PostTest TestParser], @rules["tests"])
    assert_equal(%w[SlugValidator], @rules["validators"])
    assert_equal(%w[Badge Badge::ROOT], @rules["templates"])
  end

  # Report::Result is never read through self.class, and CreatePost::Result counts only because CreatePost is used.
  def test_conditional_uses_need_a_live_owner
    assert_equal(%w[CreatePost::LABEL CreatePost::Result], @rules["polymorphic"])
    assert_equal(%w[PostPolicy PostPolicy::Scope], @rules["companions"])
  end

  def test_a_dead_owner_keeps_its_conditional_uses_dead
    controller = "app/controllers/posts_controller.rb"
    build(skip: controller) { _1.index_source("file://#{APP}/#{controller}", "class PostsController; end\n", "ruby") }

    assert_nil(@rules["polymorphic"])
    assert_includes(@graph.dead_code_candidates.map(&:name), "CreatePost::Result")
  end
end
