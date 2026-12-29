# frozen_string_literal: true

require_relative "test_helper"
require "tmpdir"
load File.expand_path("../../script/pr-queue", __dir__)

class PrQueueTest < Minitest::Test
  def item(passes, risky: false)
    { "head" => "bbbbbbbbbb", "risky" => risky, "passes" => passes }
  end

  def pass(reviewer, head, verdict = "approve") = { "reviewer" => reviewer, "head" => head, "verdict" => verdict }

  def test_only_approving_passes_on_the_current_head_count
    old = [pass("thermos-sol", "aaaaaaaaaa"), pass("thomas", "aaaaaaaaaa")]
    assert_equal %w[reviewer thomas], PrQueue.missing(item(old), 40)

    current = [pass("opus", "bbbbbbbbbb4f1c"), pass("thomas", "bbbbbbb", "nits")]
    assert_empty PrQueue.missing(item(old + current), 40)

    assert_equal %w[reviewer], PrQueue.missing(item(old + current + [pass("opus", "bbbbbbbbbb", "changes")]), 40)
  end

  def test_thomas_is_required_on_every_item_and_a_skeptic_pass_is_not_a_review
    assert_equal %w[thomas], PrQueue.missing(item([pass("thermos-sol", "bbbbbbbbbb")]), 40)
    assert_equal %w[reviewer], PrQueue.missing(item([pass("skeptic", "bbbbbbbbbb"), pass("thomas", "bbbbbbbbbb")]), 40)
    assert_equal %w[reviewer], PrQueue.missing(item([pass("thomas", "bbbbbbbbbb")]), 40)
  end

  def test_a_thermos_review_is_required_above_200_lines_or_when_the_size_is_unknown
    thomas = pass("thomas", "bbbbbbbbbb")
    passes = [pass("opus", "bbbbbbbbbb"), thomas]
    assert_empty PrQueue.missing(item(passes), 200)
    assert_equal %w[thermos], PrQueue.missing(item(passes), 201)
    assert_equal %w[thermos], PrQueue.missing(item(passes), nil)
    %w[thermos-sol thermos-opus thermos-fable].each do |who|
      assert_empty PrQueue.missing(item([pass(who, "bbbbbbbbbb"), thomas]), 201)
      assert_equal %w[thermos], PrQueue.missing(item([pass(who, "bbbbbbbbbb", "changes"), thomas]), 201)
    end
  end

  def test_a_waiver_counts_only_on_the_current_head_with_a_reason
    passes = [pass("opus", "bbbbbbbbbb"), pass("thomas", "bbbbbbbbbb")]
    waiver = { "reviewer" => "thermos", "head" => "bbbbbbb", "by" => "coordinator", "reason" => "own commit is small" }
    assert_empty PrQueue.missing(item(passes).merge("waived" => [waiver]), 216)
    assert_equal %w[thermos], PrQueue.missing(item(passes).merge("waived" => [waiver.merge("head" => "aaaaaaaaaa")]), 216)
    assert_equal %w[thermos], PrQueue.missing(item(passes).merge("waived" => [waiver.merge("reason" => "")]), 216)
  end

  def test_opening_needs_the_contribution_rules_and_a_ci_run_on_the_current_head
    ready = { "head" => "bbbbbbbbbb", "contributing" => "tests, CHANGELOG",
              "ci" => { "head" => "bbbbbbb", "ran" => ["bundle exec rake test"] } }
    fork_head = "bbbbbbbbbb4f1c"
    assert_nil PrQueue.contribution_blocker(ready, fork_head)
    [nil, " ", false, []].each do |rules|
      assert_match(/contributing:/, PrQueue.contribution_blocker(ready.merge("contributing" => rules), fork_head))
    end
    [nil, "green", { "head" => "aaaaaaaaaa", "ran" => ["rake"] }, { "head" => "bbbbbbbbbb", "ran" => [] },
     { "head" => "bbbbbbbbbb", "ran" => "rake" }, { "head" => "bbbbbbbbbb", "ran" => ["rake", nil] },
     { "head" => "bbbbbbbbbb5555", "ran" => ["rake"] }].each do |ci|
      assert_match(/ci: record on this head/, PrQueue.contribution_blocker(ready.merge("ci" => ci), fork_head))
    end
  end

  def test_only_rails_has_a_cap_on_open_prs
    prs = Array.new(15) { { number: _1, draft: false } }
    assert_equal "15/15 open", PrQueue.room("rails/rails", prs)
    assert_nil PrQueue.room("rails/rails", prs.drop(1))
    assert_nil PrQueue.room("ruby/ruby", prs)
  end

  def test_diff_facts_name_the_conflicting_files_and_the_base_commits_on_the_pr_files
    Dir.mktmpdir do |dir|
      git = ->(*args) { PrQueue.run("git", "-C", dir, "-c", "user.name=t", "-c", "user.email=t@t", *args) }
      commit = lambda do |files|
        files.each { |path, text| File.write(File.join(dir, path), text) }
        git.("add", "-A")
        git.("commit", "-q", "-m", "c")
        git.("rev-parse", "HEAD").first.strip
      end
      git.("init", "-q", "-b", "main")
      built_on = commit.({ "CHANGELOG.md" => "old\n", "lib.rb" => "a\n", "other.rb" => "x\n", "test.rb" => "t\n" })
      git.("checkout", "-q", "-b", "pr")
      commit.({ "CHANGELOG.md" => "ours\nold\n", "lib.rb" => "b\n" })
      git.("checkout", "-q", "main")
      commit.({ "other.rb" => "y\n" })
      commit.({ "test.rb" => "u\n" })

      fact = PrQueue.diff_facts(git, "main", "pr", built_on)
      assert_equal [true, [], 0, []], fact.values_at(:clean, :conflicts, :base_commits, :base_files)
      assert_equal "clean", PrQueue.merge_label(fact, "CONFLICTING")

      commit.({ "CHANGELOG.md" => "theirs\nold\n" })
      fact = PrQueue.diff_facts(git, "main", "pr", built_on)
      assert_equal [["CHANGELOG.md"], 1, ["CHANGELOG.md"]], fact.values_at(:conflicts, :base_commits, :base_files)
      assert_equal "CHANGELOG-only", PrQueue.merge_label(fact, nil)

      commit.({ "lib.rb" => "c\n" })
      fact = PrQueue.diff_facts(git, "main", "pr", built_on)
      assert_equal [%w[CHANGELOG.md lib.rb], 2], fact.values_at(:conflicts, :base_commits)
      assert_equal "CONFLICT", PrQueue.merge_label(fact, nil)
      assert_equal 2, PrQueue.diff_facts(git, "main", "pr", "").fetch(:base_commits)
      assert_nil PrQueue.diff_facts(git, "main", "pr", "0000000000").fetch(:base_commits)
    end
  end

  def test_diff_facts_list_pr_commits_with_amp_trailers
    Dir.mktmpdir do |dir|
      git = ->(*args) { PrQueue.run(PrQueue::GIT, "-C", dir, "-c", "user.name=t", "-c", "user.email=t@t", *args) }
      git.("init", "-q", "-b", "main")
      git.("commit", "-q", "--allow-empty", "-m", "base\n\nAmp-Thread-ID: T-base")
      git.("checkout", "-q", "-b", "pr")
      git.("commit", "-q", "--allow-empty", "-m", "clean\n\nSigned-off-by: t <t@t>\nCo-authored-by: Thomas Klemm <github@tklemm.eu>")
      assert_empty PrQueue.diff_facts(git, "main", "pr", "").fetch(:trailers)

      git.("commit", "-q", "--allow-empty", "-m", "ours\n\nAmp-Thread-ID: T-1\nCo-authored-by: A <a@a>")
      sha = git.("rev-parse", "--short", "HEAD").first.strip
      assert_equal ["#{sha} Amp-Thread-ID, Co-authored-by"], PrQueue.diff_facts(git, "main", "pr", "").fetch(:trailers)
    end
  end

  def test_a_for_thomas_section_is_not_part_of_the_body
    text = "---\nid: X1\n---\n\n# Title\n\nBody line.\n\n## Fixes\n\nMore.\n\n## For Thomas\n\nPrivate notes.\n"
    item = PrQueue.parse("X1.md", text)
    assert_equal "Title", item.title
    assert_equal "Body line.\n\n## Fixes\n\nMore.", item.body
    assert_equal "Body line.", PrQueue.parse("X1.md", "---\nid: X1\n---\n\n# Title\n\nBody line.\n").body
  end

  def test_a_reviewed_body_with_numbers_needs_an_evidence_path_that_exists
    problems = lambda do |state, body, evidence = nil, repo: nil, pr: nil|
      front = { "id" => "X1", "repo" => repo, "state" => state, "kind" => "perf", "evidence" => evidence, "pr" => pr }.compact.to_yaml
      PrQueue.problems(PrQueue.parse("X1.md", "#{front}---\n\n# Title\n\n#{body}\n"))
    end
    measured = "Allocations drop from 32 to 28 objects per call."
    assert_equal ["body has numbers (28 objects) but no evidence: path"], problems.("reviewed", measured)
    assert_equal ["body has numbers (42,441) but no evidence: path"], problems.("closed", "42,441 of the fallbacks go.", repo: "rails/rails", pr: 1)
    assert_empty problems.("built", measured)
    assert_empty problems.("reviewed", "Since #58211 (156cd688e9) on 8.1, 3 tests fail; see https://example.com/1.5x.")
    assert_empty problems.("closed", measured, ["script/pr-queue"])
    assert_empty problems.("closed", measured, ["docs/upstream/data/gem-census/receipts-rerun.tar.xz", "bench/upstream/zjit-stats/raw"])
    refute_empty problems.("closed", measured, ["bench/upstream/zjit-stats/ra"])
    assert_equal ['evidence "bench/upstream/gone" doesn\'t exist', "body has numbers (28 objects) but no evidence: path"],
                 problems.("closed", measured, ["bench/upstream/gone"], repo: "rails/rails", pr: 1)
    # Only the PRs opened before the rule and items closed without a PR are exempt.
    assert_empty problems.("ready", measured, repo: "ruby/ruby", pr: 19659)
    assert_equal ["body has numbers (28 objects) but no evidence: path"], problems.("ready", measured, repo: "ruby/ruby", pr: 19660)
    assert_equal ["body has numbers (28 objects) but no evidence: path"], problems.("merged", measured, repo: "rails/rails", pr: 19659)
    assert_empty problems.("closed", measured)
  end

  def test_without_a_fetched_branch_the_merge_state_comes_from_github
    assert_equal "CONFLICT(gh)", PrQueue.merge_label({ error: "fetch: denied" }, "CONFLICTING")
    assert_equal "clean(gh)", PrQueue.merge_label(nil, "MERGEABLE")
    assert_equal "", PrQueue.merge_label(nil, "UNKNOWN")
  end
end
