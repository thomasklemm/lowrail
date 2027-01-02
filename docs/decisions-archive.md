# Decisions archive

<!--
Moved out of DECISIONS.md on 2026-11-25 (cleanup agreed by Thomas on 2026-11-25). Each quoted block is verbatim from
docs/DECISIONS.md at d72d947c (only the leading "> " is added); the line above it says why it moved and what
replaced it. Nothing here is in force unless DECISIONS.md says so. Where every paragraph of the old file went, line
by line: bench/upstream/decisions-cleanup/mapping.md. Three #self-links inside quotes (to #review-gates,
#pr-descriptions-… and #code-comments-in-upstream-patches-…) pointed into the old DECISIONS.md and do not resolve here.
-->

Superseded wording, status notes about single items, one-off exceptions for items already opened, merged or closed,
and history, moved out of [DECISIONS.md](DECISIONS.md) on 2026-11-25 and 2026-11-27 ([condensation of
2026-11-27](#condensation-of-2026-11-27): the rules dropped then, and the whole file before it). The rules in force are
there; nothing here is in force. Each quote is verbatim; the line above it says why it moved and what replaced it. Three #self-links inside quotes
point to the old file and do not resolve. The paragraph-by-paragraph
mapping is in [decisions-cleanup/mapping.md](../bench/upstream/decisions-cleanup/mapping.md).

## Superseded rules

### Register intro

Replaced by the new intro, which points to this archive for earlier wording instead of git history.

> # Decision register
>
> What we pursue, what is parked and what is rejected, with the reason. Numbers live in the linked docs; this page
> records the rule and why. Rules are grouped by topic, with a date or owner only where it decides something. The
> parked runtime-lowering prototype's decisions are in [decisions-prototype.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/decisions-prototype.md). Earlier
> wording of these rules is in git history (before 2026-11-03 19:00 UTC).

### Larger orbs for long parallel runs (2026-11-03)

Replaced by [Orb time](DECISIONS.md#orb-time-thomas-2026-11-04) (2026-11-04): a1.large for builds, suites and
benchmarks, above a1.large only for a short, focused burst. The cap of 8 orbs stays.

> * **At most 8 working orbs at once** (Thomas, 2026-11-03). A larger orb (`a1.xxlarge`) is fine for long parallel
>   runs such as Ruby builds or a census; it doesn't reduce wall-time noise, and Callgrind stays primary.

### Rails PRs held until Thomas has read them, opened ready for review (2026-11-03)

Replaced by "rails/rails opens as draft" (2026-11-05) and "Every upstream PR opens as a draft, and only Thomas marks
it ready" (2026-11-05 night) under [Submission queue](DECISIONS.md#submission-queue-2026-11-03). The ruby/ruby stop
and the closing rule in the same sentence stay in DECISIONS.

>   reviews) comes after that, not instead of it. Until Thomas lifts it, no new ruby/ruby PRs open at all
>   (2026-11-03): finished candidates are recorded in the queue, not opened (ruby/ruby-bench is not covered; a fix for our own test that turns others' CI red is an approved exception,
>   2026-11-04); new rails/rails PRs are prepared through the full review path and held
>   until Thomas has read them, then opened ready for review (rails/rails asks for no draft PRs, since drafts notify
>   every watcher); open
>   PRs and issues he can't stand behind are closed with one neutral line.

### Dependent changes in one PR, never stacked (2026-11-03)

Replaced by "Stacked PRs open right away" (Thomas, 2026-11-05) under Submission queue. "One concern per PR" stays.

> * **One concern per PR.** A ruby/ruby PR touches the VM, YJIT or ZJIT, never two of them (tekknolagi on
>   [ruby#19661](https://github.com/ruby/ruby/pull/19661#issuecomment-6607345199)). Dependent changes go into one PR
>   as separate commits; open a follow-up only after its base has merged. Never stack on an open PR.

### Standing OK for the 2026-11-04 Rails round

One-off for C9 (CP-3, CP-5), C11, C13 and C15, all handled. Its "no per-orb limit and no spacing on rails/rails" was
replaced by "rails/rails: only the most urgent findings open" (2026-11-05 night) and the draft rules.

> * **Standing OK for the 2026-11-04 Rails round** (Thomas, 2026-11-04). The candidates and bug fixes from the census
>   backlog, C9 (CP-3, CP-5), C11, C13 and C15 may open on rails/rails without another read by Thomas, once they have
>   passed the full review path plus a Sol review run by the coordinator. Opening a PR on top of one of our open PRs
>   (stacking) stays out: such a candidate opens only if it applies to main on its own, otherwise after the first merges.
>   No per-orb limit and no spacing on rails/rails (Thomas): a finished, reviewed candidate opens right away.

### Rails drafts only when Thomas asks (2026-11-05)

Replaced by "Every upstream PR opens as a draft, and only Thomas marks it ready" (2026-11-05 night): agents may open
reviewed items as drafts in any repo with room. "Only Thomas marks drafts ready" is stated once there. The draft
rule and the 15-PR note stay.

>   Only Thomas marks drafts ready. Keep each PR small.
> * **rails/rails opens as draft** (Thomas, 2026-11-05): we open Rails PRs as drafts in small batches when Thomas asks,
>   preferably grouped by theme and likely reviewer. The queue no longer opens Rails PRs on its own. Drafts don't count toward GitHub's limit of 15 non-draft PRs.

### Ping after 14 days approved and unmerged

Archived because "Open PRs and issues anywhere: no pings" (Thomas, 2026-11-17) covers it: a note on an approved, unmerged PR is a ping.

> * **Approved and unmerged after 14 days:** one short, neutral note on a weekday (Thomas), never asking anyone to
>   merge. Once per PR.

### Claude Code orbs and a final Claude Code review (Thomas, 2026-11-06)

Replaced by "One detailed review instead of two" (2026-11-17) and "Thermos on Sol is the default review; Opus 5.5
instead of Claude Code" (2026-11-18). "Commits are few and clean" stays under Pull requests.

> ### Claude Code orbs and a final Claude Code review (Thomas, 2026-11-06)
>
> New work orbs run as Claude Code (`external-agent:claude-code`). Orbs that are already running may finish, but before anything goes upstream (PR, push to an open PR, body edit or reply), a separate Claude Code orb does a thorough final review. That review covers the exact head, the commit messages and the text. Its pass is recorded as `reviewer: claude-code`. Sol/Astra stay as additional gates. Commits are few and clean, and the reasoning goes in their messages.

### Sol 6.2 allowed (2026-11-17)

Replaced by "Sol reviews stay on GPT-6.1 Sol" (2026-11-25). The RUBY19659 first-use note is status.

> Models (Thomas, 2026-11-17): Astra means GPT-6 Astra (`openai/gpt-6-astra`). Sol stays GPT-6.1 Sol; Thomas allowed
> trying Sol 6.2, but it isn't offered yet.
> Sol reviews stay on GPT-6.1 Sol (Thomas, 2026-11-25): GPT-6.2 Sol's safety check stopped a JIT review as possible
> security work. Fable (`anthropic/claude-fable-5-2`) may be used wherever it helps (Thomas, 2026-11-25), such as hard
> design rounds or an extra review of a large change. A thermos review on Fable is recorded as
> `reviewer: thermos-fable` and counts where a `thermos-opus` pass does (first use: RUBY19659, 2026-11-25).

### Review rounds: skeptic, Sol via codex, Astra, thermos (Thomas, 2026-11-05)

The required passes were replaced in turn by claude-code (2026-11-06), one detailed review (2026-11-17) and
thermos-sol as the default (2026-11-18). The rest of the section stays in DECISIONS, reworded to the passes now in
force.

> ### Review rounds before anything opens (Thomas, 2026-11-05)
>
> Every upstream PR, issue or comment draft goes through as many review rounds as it needs, on its **current head**:
>
> 1. The orb's own skeptical reviewer subagent, rerun after every rewrite (most orbs have no Codex CLI).
> 2. Sol (`codex exec -m gpt-6.1-sol`, read-only), run by the coordinator on the patch and body.
> 3. Astra (`codex exec -m gpt-6-astra`) in addition for correctness changes on hot paths, Ractor/thread or
>    frozen-object semantics, and anything a maintainer has pushed back on before.
> 4. `thermos` for larger diffs (several files or a new mechanism).
>
> Every confirmed finding is fixed and the changed part reviewed again; the round ends when a pass has no must-fix.
> A head change after the last pass means another pass. An item is `reviewed` only when skeptic and Sol, Astra when
> `risky`, and thermos when the diff has more than 200 changed lines each approve (no must-fix) on its current `head`;
> `script/pr-queue open` and `ready` check this and refuse otherwise.
> Superseded 2026-11-06: claude-code replaces skeptic as a required pass (see [Claude Code orbs and a final Claude Code
> review](#claude-code-orbs-and-a-final-claude-code-review-thomas-2026-11-06)).

### Record footer in PR bodies (2026-11-14)

History of the "No footer" rule, which stays.

>   new here." Interlocking changes get one cross-link sentence with owner/repo. **No footer** (Thomas, 2026-11-15:
>   cleaner without; replaces the `<sub>` record footer of 2026-11-14, removed from every open PR the same day). How

### New orbs in the Medium agent mode (2026-11-05 night)

Already marked superseded (2026-11-06, Claude Code orbs; since 2026-11-18 Opus 5.5 threads).

> * **New orbs run in the Medium agent mode** (GPT, plenty of tokens); orb size as the task needs. Superseded
>   2026-11-06: Claude Code orbs, see [Review gates](#review-gates).

## Merged duplicates

Stated once in DECISIONS now; the wording here was folded into the section named.

"PR descriptions: see below": a pointer to the section in the same chapter.

> * **PR descriptions:** see [PR descriptions](#pr-descriptions-thomas-2026-11-03-to-11-05) below.

Gems cap: the cap of 2 unanswered PRs per repository is under Submission queue; the playbook keeps "check maintainer
activity and the repo's idioms".

> * **Gems: at most 2 unanswered PRs per repository** (Thomas). Check maintainer activity and the repo's idioms
>   before building.

Code comments: merged into [No unnecessary code comments in upstream PRs](DECISIONS.md#no-unnecessary-code-comments-in-upstream-prs-thomas-2026-11-10),
together with the 2026-11-18 maintainer rule and the byroot quote.

> * **No code comments** unless the code would be misread without them; why a change is equivalent goes in the body.

>   The same goes for code comments (Thomas, 2026-11-18): a comment stays only where that file's maintainer would keep
>   one, because a reader would otherwise undo or misread the line; one line, why not what, in the file's own style.

> ### Code comments in upstream patches (byroot on #59555, 2026-11-05)
>
> byroot, on the comment above our `Array#index_with`: "This isn't something that should be surfaced in Rails docs.
> it's an implementation detail. If anything that specialized version could be `:nodoc:`. I don't mind AI PRs, but
> please read them and curb their tendency to spew tons of comments." Fixed in #59659 by deleting the comment.
> (`class Array` is already `# :nodoc:` in that file, so the comment never reached the API docs. The volume was the
> real problem.)

> * **Comments are the exception.** Add one only when a reader would otherwise undo the code. Then it is one line,
>   and it says why, not what. Explanations of cost, Ruby internals or the regression belong in the PR body or the
>   Lowrail record.

> ## No unnecessary code comments in upstream PRs (Thomas, 2026-11-10)
>
> Superfluous comments read as AI slop (byroot on #59555, see [Code comments in upstream
> patches](#code-comments-in-upstream-patches-byroot-on-59555-2026-11-05)). A standing rule for every upstream PR:
>
> * **A code comment stays only when a reader would otherwise undo or misread the code.** Then it is one short line
>   that says why, not what, and the diff keeps the comment density of the surrounding upstream code.
> * **No comments that** restate the code, narrate the change, mention the PR, the benchmark or the measurement, or
>   explain what was removed. Those belong in the commit message, the PR body or the Lowrail record.

## Status notes and one-off exceptions

### Census 11 regressions (2026-11-25)

IX1 opened as a draft (rails/rails#59976); TA1 is superseded by rails#59858. The cap of 22 stays under Submission queue.

> * **Census 11 regressions** (coordinator, delegated by Thomas, 2026-11-25): IX1 (IndexDefinition readers removed by rails#59850; GitLab, Mastodon, online_migrations, active_record_doctor) opens as a rails/rails draft in the last free slot (22) once thermos-sol approves the exact head. TA1 (token-auth scheme argument) does not open: thermos-sol found it duplicates the open rails#59858 (czj, 2026-11-18), which also handles an optional third parameter that TA1 gets wrong; superseded, cap back to 22.

### Lead 7

>   check it before building. Lead 7 was built and then found to be row 7, assigned to k0kubun, so it stays unopened.

### Ready order given to Thomas (2026-11-05 night)

>   pass on the exact head; neither the coordinator nor W1 runs `script/pr-queue ready`. Ready order he was given:
>   #59662 OP8, #59663 ZM1, #59661 OP1, #59667 DC1, #59668 E2b.

### ruby/ruby cap and exceptions, as of 2026-11-25

"20 before" is history. F1 (ruby/ruby#19899) and BX1 (#19919) are closed, ZNE1 (#19909) merged, ZS1 (#19912) and
ZSV1 (#20169, draft) opened; BX1's lift of the two-a-week pace went with it. The lead 3 exception (held as ZL3) and the
moratorium stay in DECISIONS.

> * **ruby/ruby:** at most 10 of our PRs open, counting all of them (VM, ZJIT, YJIT, backports) (Thomas, 2026-11-04;
>   20 before). We have to get better at ruby/ruby PRs first, so none open for now, not even under the cap. The ones
>   already open stay open unless there is a reason to close one and report it as an issue instead; such a close is
>   proposed to Thomas with the reason. The previously recorded slots (GC pool-budget fix, lead 3, Z13's top lead,
>   Shopify/ruby#1064, #1065, #1091, #1058) stay in the queue and do not open.
>   Exception (Thomas, 2026-11-14): the small-Hash regression on master (F1, round 2) and ZJIT lead 3 (receiver classes
>   missing from a polymorphic send's profile) go upstream as PRs once built and reviewed, after the "Thomas can explain
>   it first" step. Exception (Thomas, 2026-11-15): ZS1, ZJIT specialization of Symbol block arguments (`&:sym`,
>   Shopify/ruby#1014's open "later step" after ruby/ruby#18180), because apps and gems use it everywhere; built with
>   Fable 5.2, same "Thomas can explain it first" step before opening. Closed the same day without a PR: the reachable ceiling is 0.04–0.38% of an
>   iteration on Rails main, and the send side is on Rafael França's unmerged Shopify branch, the yield side on k0kubun's
>   (docs/upstream/zjit-symbol-block.md).
>   Exception (Thomas, 2026-11-15): ZNE1, ZJIT handling of `!=` whose `!=` is `BasicObject#!=`, after skipkayhil closed
>   rails/rails#59811 with "Let's fix this in the JITs?"; a PR instead of a comment there, built with Fable 5.2. Exception (Thomas, 2026-11-16): BX1, the Ruby 4.1 regression where `bundle exec ruby -rGEM` loads the newest installed GEM instead of the locked one (round 3), goes upstream as a PR with the repro in its body instead of a Redmine issue ("easier for the maintainers"), once built and reviewed; this also lifts the two-a-week pace for it. Exception (Thomas, 2026-11-25): ZSV1, ZJIT profiling of the real class for `setinstancevariable` (Shopify/ruby#1122), opens as a draft once rebased onto current master and approved by thermos-sol and Astra on the exact head. The script's ruby/ruby cap is the 10 above; the moratorium holds for every other item.

### Compatibility PRs already open (2026-11-05 night)

>   inventory with callers and proposed fixes. The ones already open stay (blind_index#62 and scimitar#172 say they wait
>   for the beta).

### Held ideas closed on 11-05

>   Such ideas stay with us as `held` queue items ("parked idea" in the note) and are not opened later as they are;
>   #59673 PM1, #59674 PM3 and #59677 CB2 were closed on 11-05 for this reason.

### Old pins: rails/rails#59676

>   current releases of Rails, Ruby and gems. rails/rails#59676 (minitest 5.1–5.17, found via
>   active_model_serializers' old dev pin) stays open, but no more of this kind.

### Private-API restores that met the bar (2026-11-04)

The three conditions and the private-breakage rule stay in DECISIONS; the item states are status.

>   The PR says openly that the API is private and names the callers. #59629 (`find_template`), #59630
>   (`filter_proxies`) and AR-4 (`where!`/`having!` binds) meet all three and stay open or queued. Private
>   breakage that fails any of them (build_bind_attribute, `_prefixes`, Vary changes) is record-only, or goes to the
>   gem or app when the fix there is small and the maintainers are active.

### Orb CPU measured on 2026-11-04

> * Check usage with `amp orb system-metrics <thread>` (cores, memory, CPU over time) before choosing a size for a
>   similar task. Measured on 2026-11-04: all 17 active orbs were a1.large; the coordinator, the watcher, C15 and G2
>   averaged 3–10 % CPU, and the busiest workers 50–65 %.

### Bets table as of 2026-11-25

DECISIONS keeps each bet's goal and doc; progress and results live in those docs. The closing paragraph moved
because its reasons are history: E2 and Z13 were chosen on 2026-11-03 and Z13 is done. The C8 slot has no dated
replacement: C8 is done, C8-1 is built and unopened, and since 2026-11-25 the bets set the orb allocation.

> | Bet | Goal | Doc |
> | --- | --- | --- |
> | Z10 | per-ISEQ ZJIT stats on the apps; leads 7 and 3 are being built | [zjit-iseq-leads](upstream/zjit-iseq-leads.md) |
> | F1 | frontier census: 20 apps on Rails main × master, ZJIT fallbacks and exits | [measurement-matrix](upstream/measurement-matrix.md) |
> | F2 | our merged Rails PRs under ZJIT | [measurement-matrix](upstream/measurement-matrix.md) |
> | C8 | census 8 (CPU and allocations) on 4.0.9 and pinned master | [census](upstream/census.md) |
> | Z5–Z8, Z12 | objtostring, compile speed, cfunc paths, stats correctness, warmup | [zjit-shortlist](upstream/zjit-shortlist.md) |
> | Z2, Z11 | ZJIT differential on Rails and app suites: done, no divergence | [zjit-app-differential](upstream/zjit-app-differential.md) |
> | V1, A1, S1 | Action View, Active Record and JSON serialization CPU | [actionview-cpu](upstream/actionview-cpu.md) · [activerecord-cpu](upstream/activerecord-cpu.md) · [serialization-cpu](upstream/serialization-cpu.md) |
> | G1, I18N | gem census; i18n deep dive; gem request census and round 2 (rack K1 #2550, nokogiri N1 #3759 open; i18n, tzinfo, importmap-rails, mail left alone) | [gem-census](upstream/gem-census.md) · [i18n-performance](upstream/i18n-performance.md) · [gem-request-census](upstream/gem-request-census.md) · [round 2](upstream/gem-request-census-2.md) |
> | R6 | relation delegators `...`, `default_scope` owner checks | [rails-r6-leads](upstream/rails-r6-leads.md) |
> | E2 | make the 13 census configurations that fail on Ruby master install, via gem fixes upstream; doubles the corpus every ZJIT pass sees. 11 of 13 install; Chatwoot and Flow are blocked | [gems-on-master](upstream/gems-on-master.md) |
> | Z13 | where ZJIT spends more Ir than YJIT on railsbench, lobsters and shipit, classified into buckets that become leads (2026-11-15). Done 11-15 on master `3be2b028a7`, JIT-flat and fixed heap: ZJIT +3.4% / +6.4% / +16.3%; polymorphic fallbacks 41%, codegen 33%, blocks 25%, ivars 9%, protected and `send` 9% of the gap, almost all known and owned upstream. New: OO1 (`OrderedOptions#_get` public, held: wins per call on 4.0.9, whole requests don't move), data for Shopify/ruby#1109 (draft, not posted); `&:sym` block args are about 1% of the gap and with ZS1 | [zjit-yjit-gap](upstream/zjit-yjit-gap.md) |
> | Z1-2 | ZJIT vs YJIT on real apps on master and on k0kubun's `zjit-headline2` (Shopify/ruby#1030), which gaps are unowned, then the Z11 differential on headline2 before it lands (2026-11-25). Done 11-25: headline2 `f2c3f457ff` runs 5.9–10.6% fewer instructions than YJIT on railsbench, lobsters, shipit, Campfire, Writebook and Blog, master 3.3–14.3% more; every remaining ZJIT-only cost is owned (k0kubun's later branches, #19949, #19617, our #19982), so no issue drafts; no divergence in three app suites, btest, test-all and the yield and ZS1 probes | [zjit-gap-census-2](upstream/zjit-gap-census-2.md) |
> | P-MAP | full-request stack map under YJIT by layer (Puma/Rack to drivers, GC, YJIT), leads outside Rails (2026-11-05). Done 11-14: flat below the layers; allow_browser (AB1) built, MK1 held below noise | [p-map](upstream/p-map.md) |
> | QB1 | how much of AR query building repeats per request and could be cached (2026-11-14). Done 11-14: 97% of it is built per query and repeats with only binds changing, but it is flat over stages and entry points; the exact levers are in association scopes: #59212 (open, not ours, up to 2.0%) and MB1 (blank merge into a relation without conditions, 0.4–1.4% of association-heavy pages; reviewed: opus approves, claude-code nits, after one round of changes) | [query-building](upstream/query-building.md) |
> | P-TEST | per-test framework overhead in real Rails test suites: fixtures, transactions, setup, reporters (2026-11-05) | test-overhead (planned) |
> | P-DRV | database driver result path: sqlite3, pg, trilogy, per row and per query (2026-11-05) | driver-cpu (planned) |
> | DEF8 | what every new app pays per request: each default piece of `rails new` from main switched off in turn and priced (default, `--api`, Tailwind; 20-field scaffold), ranked by cost × reach (2026-11-14). Done 11-14: importmap tags 18%, allow_browser 13% (AB1), info logging 10%, `:app` stylesheet 9% of a bare page under YJIT; IM1 (importmap-rails) and QL1 (Rails) built | [rails8-defaults](upstream/rails8-defaults.md) |
> | VM1 | what P-MAP's VM share (18–32%) and allocation/GC share (17–23%) under YJIT are made of on real request paths, mapped to Rails lines and ranked by share × reach (2026-11-15). Done 11-15: interpretation is 0.2–0.6% of instructions; the bucket is C calling back into Ruby, generic sends and call helpers, from mechanisms inherent to Rails' design or parked YJIT limits; allocation has no lever beyond the censuses. Built: TE2 (`tag_options` `!=` → `==`); TE1 (tag escapes without `super`) held, since it drops real prepends of `unwrapped_html_escape` (angular_xss, Discourse) | [vm-share](upstream/vm-share.md) |
> | FLK1 | make rails/rails CI less flaky: rank intermittent failures on main and unrelated PR jobs over Sep 17–Nov 15 (2,430 builds), find causes, fix the exact ones in one bundled PR, one commit per cause (2026-11-15). Top causes by volume are outside Rails (Buildkite agent interruptions; a Ruby Ractor `require` bug, mitigated on main). Built: Server-Timing sleep tolerances, Ractor proxy pin leak; the server restart test stays open (cause on CI not established) | [rails-ci-flakiness](upstream/rails-ci-flakiness.md) |
>
> Chosen 2026-11-03 for reach. E2 unblocks ZJIT measurement on Mastodon, Discourse, Chatwoot, Lobsters and Loomio, and
> the gem fixes are needed for 4.1 anyway. Z13 measures the gap to YJIT directly instead of inferring it from fallback
> counts. One orb slot stays reserved for Rails candidates from C8's CPU census; the Rails queue is otherwise empty.

## History

> ## Bet: what our merged Rails PRs add up to (2026-11-04)
>
> Main against main with 39 of our merged perf PRs reverted (five conflict and stay in both trees), Ruby 4.0.9, fixed
> heap ([merged-sum](upstream/merged-sum.md)): census allocations −3.8% per workload in five apps (A/A ≤ 0.04%, 52/52
> workloads move), ruby-bench −1.2% to −9.7% objects per iteration, and −2.0% to −7.0% instructions on erubi-rails,
> railsbench and shipit (A/A ≤ 0.54%). Lobsters' ruby-bench instructions and every app-level YJIT row fail their A/A
> and are not claimed. Ten PR groups carry 85% of the allocations; the WhereClause and database-statement groups lead.
> For our own picture; nothing posted.

> ## Learnings from 2026-11-03
>
> The incidents behind the rules above, kept so the rules keep their reasons:
>
> * Two Shopify/ruby#1039 comments and one ruby/ruby#18960 comment were deleted as unsolicited data → comment rules.
> * A draft offering to close ours if a maintainer would rather land the rows himself read as credit-seeking (not
>   posted) → collaborative, not credit-seeking.
> * fatkodima on [rails#59577](https://github.com/rails/rails/pull/59577#issuecomment-6606427493) asked for
>   provenance and impact and called the code more complex for questionable benefit; #59577 and #59557 went too far
>   → CPU and provenance in the body, readability gate.
> * cbor-ruby#43 duplicated nobu's open #31; tiktoken_ruby#130 and ruby/ruby#16909 were missed → search before
>   building.
> * tekknolagi called our dense #1058 reply unreadable LLM shorthand and asked not to be made a proxy for it; Thomas
>   edits that reply himself → plain language upstream, with an outsider-readability pass.
> * A bare `#19583` in Shopify/ruby linked the wrong repo twice → owner/repo on every reference.
> * The 64 MiB ZJIT default filled in most app passes → memory flags and the zero-OOM check.
> * #19665 was relayed as a correctness fix and is not; Discourse and Mastodon were named as old-Bundler examples and
>   lock 4.0.23 → orb reports are claims.
> * S1, C7-1, I2 and C1 each needed three to five review rounds for the same classes of difference → exactness
>   checklist.
> * Several limits were set and changed within one day → one cap per repo, named exceptions, recorded here.

## Condensation of 2026-11-27

DECISIONS.md was condensed on 2026-11-27 to the rules that hold today, at Thomas's direction, after the Rust core and
the lowering runtime were paused. Every rule kept its meaning except the ones listed here, each dropped as obsolete
or narrowed by a newer decision, with the reason. Wording, examples and incidents that only explained a rule were
shortened; they are in the verbatim copy below.

### Rules dropped or resolved

1. **rails/rails "only the most urgent findings open until our open count is clearly lower"** (2026-11-05 night) and
   **the tool cap of 25 (22 before), "above that, ask Thomas"** (2026-11-25). Replaced by the newer rule (Thomas,
   2026-11-27): at most 15 open on rails/rails, drafts included, as GitHub enforces since rafaelfranca turned on draft
   counting, and a PR opens ready once every pass approves the exact head. `script/pr-queue` already used 15.
2. **"rails/rails opens as draft"** (2026-11-05). Replaced on 2026-11-27 (opens ready); the old rule was already marked
   replaced in DECISIONS.
3. **"Every upstream PR opens as a draft, and only Thomas marks it ready"** is narrowed to every repository except
   rails/rails, which opens ready (2026-11-27). Only Thomas marks a draft ready, unchanged.
4. **ruby/ruby "none open for now, not even under the cap"** is restated as "none open unless Thomas names the item",
   which is how it has worked since the 2026-11-14 exceptions (F1, lead 3, ZS1, ZNE1, BX1, ZSV1). The exceptions
   already opened or closed were in this archive already; only ZL3 (lead 3, unopened) stays named in DECISIONS.
   "Thomas owns the ruby/ruby review conversation … This is the precondition for lifting the ruby/ruby stop" lost its
   last sentence, since the stop is lifted per named item.
5. **"One detailed review instead of two" (2026-11-17): one claude-code pass is the required review.** Superseded by
   thermos-sol as the default and detailed review (2026-11-18). Recorded claude-code passes keep counting, as before.
6. **"Primary review": Sol Thermos for Rails and gems, Astra Thermos for ruby/ruby, before the queue** (2026-11-03,
   updated 2026-11-25). Merged into "Required passes": thermos-sol on every head, Astra in addition on every ruby/ruby
   head and on `risky` items. "Before the queue" predates the queue format of 2026-11-05, where items enter at `built`
   and the passes gate `reviewed`; nothing opens before them, as before.
7. **"Extra adversarial Astra round for critical changes": Astra for Rails and gems, Sol for ruby/ruby** (2026-11-03).
   Merged: critical changes are `risky`, so Astra runs after the detailed review with the adversarial brief. For
   ruby/ruby, where Sol was the second round, thermos-sol and Astra both run on every head, so both reviewers still
   see it; the order (Sol adversarial after an Astra primary) is no longer prescribed.
8. **"Review rounds before anything opens" (2026-11-05): "thermos for larger diffs (several files or a new
   mechanism)" as a separate pass.** thermos-sol is a thermos review and fills that slot; the 200-line threshold in
   `script/pr-queue` is unchanged.
9. **"claude-code and Sol look at every added comment line"** becomes "every review pass", since claude-code is no
   longer the required reviewer. Same check.
10. **Orb price list, Orb Saver Mode, and "a1.medium (was a1.large)"** are facts about Amp billing at the time, not
    rules; the sizing rule stays.
11. **"Wall time measured on orbs; Thomas's Mac gave ±4.5% A/A while in use, so it isn't used"**: the reason is kept
    here; the rule is covered by "Orbs only, not Thomas's Mac" (2026-11-17).
12. **"4.1.0-preview1 was dropped" with its reasons**: kept as "not on 4.1 previews"; the reasons are below.
13. **"Gems: at most 2 … (no limit before)"** and similar notes of earlier values: history.
14. **The register intro's pointer to the 2026-11-25 cleanup mapping**: replaced by a pointer to this section.
15. **byroot learnings (2026-11-10): "Report the worst row in the body"** is read together with the newer "Realistic
    sizes upstream" (2026-11-14): the worst row is reported, in the body only within realistic sizes, and rows beyond
    them stay in the record. This is how the two were applied since 2026-11-14 (rails/rails#59804's rows were cut).

Decided the same day (Thomas, 2026-11-27): Astra on the exact head before opening for every item, not only risky
ones; Opus and Fable as regular reviewers, ending their stand-in role; the coordinator picks reviewers freely above
that floor. Before that decision the following were not dropped, though they look temporary: the Opus/Fable stand-in for Sol and Astra (2026-11-14, "until Thomas says
otherwise"; `script/pr-queue` still implements it), and the compatibility-PR freeze until the Rails 8.2 beta.

### DECISIONS.md as of 2026-11-27, before the condensation

Verbatim from `docs/DECISIONS.md` at 16b5349195 (only the leading "> " is added). The rule "Cite only relevant, current projects,
most important first" (Thomas, 2026-11-27), added on main in c7795974 after this copy, is in DECISIONS word for word. Its #self-links point into the old
file and may not resolve.

> # Decision register
>
> What we pursue, what is parked and what is rejected, with the reason. Numbers live in the linked docs; this page
> records the rules in force and why, each stated once and grouped by topic, with a date or owner only where it
> decides something. Superseded wording, one-off exceptions for items already opened or closed, status notes and the
> incidents behind the rules moved to [decisions-archive.md](decisions-archive.md) on 2026-11-25. The parked
> runtime-lowering prototype's decisions are in [decisions-prototype.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/decisions-prototype.md).
>
> ## Lowrail reoriented toward upstream fixes and advisory types (2026-11-02)
>
> Lowrail's boot facts, allocation censuses and JIT fallback counts found work maintainers accepted (seven Rails
> PRs, sqlite3-ruby#758, Prism#4298, three Campfire PRs and five ruby/ruby JIT fixes by 2026-11-02;
> [ledger](upstream/contributions.md)). Its own runtime lowering failed the YJIT gate
> ([Bet S](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/decisions-prototype.md#bet-s-runtime-lowering-parked-2026-10-23)). Feature #22459 was declined
> (tenderlovemaking: it is the JIT's job, fix the framework code; alanwu: no reason to ship the primitive), and
> ruby/ruby#19488 was closed for too little gain (≈0.07% of railsbench sends).
>
> **Decision.** Lowrail is a discovery tool. It measures real open-source Rails apps on Rails main, finds avoidable
> work, and upstreams small, exact fixes where the work lives: Rails, Ruby/ZJIT, gems. Finding ZJIT leads in those
> apps is a goal of its own. Advisory types/MCP are parked ([types-usefulness](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/types-usefulness.md)). The runtime
> gem, guards and sealed tier stay in the tree as research, unchanged and not promoted. Stopped: new interpreter-Ir
> pricing, sealed-tier breadth, guarded endpoints, Rails 8.2 sealed re-certification, further promotion of #22459.
>
> **Prefer broad, idiomatic patterns** that every app runs (`where`, SELECT compilation, `tag.*`, params/enum
> `fetch`, block forwarding) over single-app hotspots. App numbers are breadth evidence, not the headline.
>
> ## Performance across the stack, compatibility as inventory (Thomas, 2026-11-05 night)
>
> * **Main topic again: performance across the whole stack** (Ruby runtime and GC, C extensions and drivers, Rack
>   and Puma, Rails, the gems apps use). YJIT is the production reference; interpreter numbers alone don't carry a claim.
> * **No new compatibility PRs for Rails main** (Rails or gems) until the Rails 8.2 beta. The Rails-internal design can
>   still change, and then we decide what to fix in Rails and what outside. Until then such findings go into an
>   inventory with callers and proposed fixes.
>   Exception (Thomas, 2026-11-26): ClosureTree/with_advisory_lock#150 (WAL150) went ready for review before the beta; for that PR only.
> * **Only PRs with large relevance open** (Thomas, 2026-11-05 night). A candidate opens only if its effect reaches
>   many apps or a widely used gem, or a whole request, test run or ruby-bench benchmark moves measurably. Small
>   per-call wins in niche gems or rare paths, and fixes for niche gems (scimitar#172 was the example), are recorded,
>   not opened. Every item states its reach in `impact` (who runs it, how often, how much of a request) before review.
>   Such ideas stay with us as `held` queue items ("parked idea" in the note) and are not opened later as they are.
> * **Focus on Rails, central gems and Ruby; no ecosystem fixing** (Thomas, 2026-11-06). Fixing the Rails ecosystem
>   for 8.2 isn't our job. We don't open fixes in individual apps or niche gems for Rails-main breakage (Zammad,
>   authlogic, Mastodon: recorded in [contributions](upstream/contributions.md), not submitted). Upstream work goes
>   where it reaches every Rails app: Rails, the central gems (Rack, drivers, Puma and the like), Ruby, ruby-bench.
> * **Projects with restrictive AI policies get no upstream reports or fixes** (Thomas, 2026-11-06), for example
>   Mastodon (Assisted-by trailer, human-written descriptions, no agent-opened PRs). We still use them as
>   measurement corpus and record what we find.
> * **Current versions only; no fixes for old pins** (Thomas, 2026-11-06). A break that only shows up with an old,
>   long-superseded dependency version (an ancient minitest pin in a gem's dev dependencies, for example) is not
>   worth a PR, even if the old version is inside a declared range. Evidence and fixes target what apps actually run:
>   current releases of Rails, Ruby and gems.
>
> ## Bets
>
> Priorities (Thomas, 2026-11-03): Rails and ZJIT first, then gems. Parked: types/MCP, YJIT, ruby/uri, the Campfire
> lead. States change often; each bet's doc is the source of truth.
>
> * **Three big bets in parallel** (Thomas, 2026-11-25: "wir können überall tief reingehen"): ZJIT gaps on real Rails apps beyond k0kubun's zjit-headline2 (zjit-gap-census-2), unreleased Rails 8.2 regressions (rails-main-census-11), and lowrail-profile as a tool for any Rails app (plan first). The coordinator runs and reviews them; upstream posts still need Thomas.
> * **Next bets after the first three** (Thomas, 2026-11-25 evening): (a) run lowrail-profile on 5-8 unfamiliar open-source Rails apps and turn costly gem lines into upstream fixes; (b) correctness before Ruby 4.1: weekly differential of the census app suites on Ruby master (interpreter, YJIT, ZJIT) and on zjit-headline2, minimized and bisected; (c) a list of our open rails/rails PRs that could close or be bundled, for Thomas to decide; (d) Lowrail tooling: an ownership check before opening, raw-data retention before archiving a thread, and a trailer-refusing pre-push hook in fork checkouts. ZJIT performance asks pause: zjit-headline2 is ahead of YJIT on every measured app (zjit-gap-census-2).
> * **lowrail-profile 0.1** (Thomas, 2026-11-25, all six recommendations of docs/profile-release-plan.md): a second gemspec `lowrail-profile` in gem/ without lowering code; published on rubygems.org; floor Ruby 3.3 and Rails 7.2 if M2 holds, otherwise 4.0 and 8.1; --record and --workloads ship as experimental (writes behind --allow-writes); a dated ledger snapshot is bundled; proof on Campfire, Lobsters and CodeTriage plus a floor-version app. M1-M5 start now; the release itself (M6) needs Thomas again. Thomas, 2026-11-25 evening: no release yet, not even rc1; first an intensive field test on all census apps (or a set Thomas agrees to), next to the unfamiliar-app sweep.
> * **lowrail-profile 0.1: no gate** (2026-11-25, decided by the coordinator under Thomas's delegation): compare is a report (exit 0 whatever it lists, 2 on invalid evidence or captures of several processes), because even captured in one process Hackatime's unchanged heads were flagged 12.5% of the time (4.4% for the CI job that profiles head twice; with three base captures 3.3% for one compare, 1.7% for the CI job) and its plant was found half the time, from 0.7% data noise in one action ([profile-gate-design](profile-gate-design.md)). A gate with a noise model from several base captures is a candidate for 0.2.
>
> | Bet | Goal | Doc |
> | --- | --- | --- |
> | Z10 | per-ISEQ ZJIT stats on the apps | [zjit-iseq-leads](upstream/zjit-iseq-leads.md) |
> | F1 | frontier census: 20 apps on Rails main × master, ZJIT fallbacks and exits | [measurement-matrix](upstream/measurement-matrix.md) |
> | F2 | our merged Rails PRs under ZJIT | [measurement-matrix](upstream/measurement-matrix.md) |
> | C8 | census 8 (CPU and allocations) on 4.0.9 and pinned master | [census](upstream/census.md) |
> | Z5–Z8, Z12 | objtostring, compile speed, cfunc paths, stats correctness, warmup | [zjit-shortlist](upstream/zjit-shortlist.md) |
> | Z2, Z11 | ZJIT differential on Rails and app suites: done, no divergence | [zjit-app-differential](upstream/zjit-app-differential.md) |
> | V1, A1, S1 | Action View, Active Record and JSON serialization CPU | [actionview-cpu](upstream/actionview-cpu.md) · [activerecord-cpu](upstream/activerecord-cpu.md) · [serialization-cpu](upstream/serialization-cpu.md) |
> | G1, I18N | gem census; i18n deep dive; gem request census and round 2 | [gem-census](upstream/gem-census.md) · [i18n-performance](upstream/i18n-performance.md) · [gem-request-census](upstream/gem-request-census.md) · [round 2](upstream/gem-request-census-2.md) |
> | R6 | relation delegators `...`, `default_scope` owner checks | [rails-r6-leads](upstream/rails-r6-leads.md) |
> | E2 | make the 13 census configurations that fail on Ruby master install, via gem fixes upstream; doubles the corpus every ZJIT pass sees | [gems-on-master](upstream/gems-on-master.md) |
> | Z13 | where ZJIT spends more Ir than YJIT on railsbench, lobsters and shipit, classified into buckets that become leads (2026-11-15); done | [zjit-yjit-gap](upstream/zjit-yjit-gap.md) |
> | Z1-2 | ZJIT vs YJIT on real apps on master and on k0kubun's `zjit-headline2` (Shopify/ruby#1030), which gaps are unowned, then the Z11 differential on headline2 before it lands (2026-11-25); done | [zjit-gap-census-2](upstream/zjit-gap-census-2.md) |
> | P-MAP | full-request stack map under YJIT by layer (Puma/Rack to drivers, GC, YJIT), leads outside Rails (2026-11-05); done | [p-map](upstream/p-map.md) |
> | QB1 | how much of AR query building repeats per request and could be cached (2026-11-14); done | [query-building](upstream/query-building.md) |
> | P-TEST | per-test framework overhead in real Rails test suites: fixtures, transactions, setup, reporters (2026-11-05) | test-overhead (planned) |
> | P-DRV | database driver result path: sqlite3, pg, trilogy, per row and per query (2026-11-05) | driver-cpu (planned) |
> | DEF8 | what every new app pays per request: each default piece of `rails new` from main switched off in turn and priced (default, `--api`, Tailwind; 20-field scaffold), ranked by cost × reach (2026-11-14); done | [rails8-defaults](upstream/rails8-defaults.md) |
> | VM1 | what P-MAP's VM share (18–32%) and allocation/GC share (17–23%) under YJIT are made of on real request paths, mapped to Rails lines and ranked by share × reach (2026-11-15); done | [vm-share](upstream/vm-share.md) |
> | FLK1 | make rails/rails CI less flaky: rank intermittent failures on main and unrelated PR jobs, find causes, fix the exact ones in one bundled PR, one commit per cause (2026-11-15) | [rails-ci-flakiness](upstream/rails-ci-flakiness.md) |
>
> ## Working mode
>
> * **Decide, then document** (Thomas, 2026-11-03). Within these rules, go with the recommendation you think is
>   right and record it here with its reason, instead of asking. Ask Thomas only for destructive or irreversible
>   actions, releases, visibility changes, reversing a decision he made, and before posting a reply that pushes back
>   on a maintainer or answers an "is this worth it" challenge.
> * **Orb reports are claims.** Check a decision-bearing fact before relaying it.
> * **Child orbs don't notify Thomas** (Thomas, 2026-11-04). They report only to the coordinating thread with
>   send_thread_message, never with notify_user, and their threads are snoozed indefinitely. The coordinator relays.
> * **At most 8 working orbs at once** (Thomas, 2026-11-03). Sizes: [Orb time](#orb-time-thomas-2026-11-04).
> * **No upstream references in Lowrail commit messages.** A commit message containing `owner/repo#N` or an issue or
>   PR URL puts a public "added a commit that references this issue" entry on that upstream thread, and a force-push
>   does not remove it. Name upstream work in plain words or by queue item ID in commit messages ("ZNE1: body
>   rewording", "Ledger: the Kernel#dup reply"); numbers and links belong in the docs, where they create no entry.
>   Since 2026-11-15 `script/hooks/pre-push` refuses such a commit (Thomas, after entries on four upstream threads
>   on 2026-11-15; history left as it is).
> * **Commit identity.** Commits are authored and committed by Thomas Klemm `<github@tklemm.eu>` via `/usr/bin/git`,
>   with no Amp or co-author trailer (`/opt/git` adds one). Upstream: one commit per fix on a freshly fetched base.
>   Before every push to a fork branch or upstream, check `git log --format='%(trailers:only)' base..HEAD` is empty
>   (Thomas, 2026-11-05: in public repos it must not land). In Lowrail the ones already on main stay, and since
>   2026-11-14 `script/hooks/pre-push`, which `.agents/setup` installs, refuses to push a commit whose message has an
>   `Amp-Thread-ID:` or `Co-authored-by:` trailer. `script/commit -F msgfile` commits the index that way in Lowrail and upstream
>   checkouts and verifies it. Git rewrites drop the signature, so sync with `script/git-signed pull --rebase origin
>   main` before a push; `script/pr-queue rebase` signs on its own. `script/install-fork-hooks DIR` gives an upstream checkout a pre-push hook that refuses
>   our commits not yet on a remote with an Amp-Thread-ID or Amp co-author trailer, or another author or committer than
>   Thomas (2026-11-25, after two Rails fork commits carried Amp-Thread-ID); run it on every fork clone before its first push.
>
> ### Orbs only, not Thomas's Mac (Thomas, 2026-11-17)
>
> All work runs in orbs. The Mac runner is not used: test suites there open sockets and macOS asks Thomas to allow
> incoming connections for `ruby`. arm64-only checks are skipped unless Thomas offers the Mac for one specific run.
>
> ### Orb time (Thomas, 2026-11-04)
>
> Amp orbs are billed per minute while running, by size (a1.tiny 1 CPU/2 GB $0.08/h, small 2/4 $0.17, medium 4/8
> $0.33, large 8/16 $0.66, xxlarge 16/32 $1.32). A paused orb costs nothing; an orb pauses 5 minutes after its agent
> finishes (20 after a human interaction), and immediately when the thread is archived. Orb Saver Mode is on, so
> opening a thread doesn't wake it.
>
> * **a1.medium minimum, a1.large is fine.** The project default is **a1.medium** (was a1.large); smaller orbs are
>   too small (Thomas, 2026-11-04). Pass `orb_size` on every create_thread: **a1.medium** for watchers, coordination,
>   reviews, ledger and docs work and light suites; **a1.large** for Ruby builds, Rails framework suites, app and gem
>   suites, differential harnesses and benchmarks. **Above a1.large** (xxlarge, 3xlarge) only for a short, focused
>   burst that needs it, such as a full Rails matrix or a parallel bisect; say why in the prompt and archive the
>   thread as soon as that step is done.
> * **One central watcher** (W1) watches every open upstream PR every 30 minutes and reports only what
>   matters; worker orbs keep no PR watch schedules.
> * **Let orbs pause:** no sleep loops or long polling, finish a step and stop; stop long-running services when done;
>   batch messages to other threads, since every message wakes the receiving orb for at least 5 minutes.
> * **Archive finished orbs** instead of leaving them open; their records live in this repo.
> * Check usage with `amp orb system-metrics <thread>` (cores, memory, CPU over time) before choosing a size for a
>   similar task.
>
> ## Upstream etiquette
>
> * **Comment only when the thread needs it:** to answer a question asked there, to report a bug or a verified fix
>   that bears on it, or with a change the thread is waiting for. Benchmarks of others' PRs, related breadth (e.g.
>   Rails data on k0kubun's lobsters burndown Shopify/ruby#1039), overlap with our PRs and comments that claim an
>   issue stay in our docs; our PR is the claim. Never ask anyone to merge, rerun or review faster.
> * **Collaborative, not credit-seeking** (Thomas, 2026-11-03). Upstream work is shared. Don't point out overlap
>   with our PRs, ask who lands what, or offer to close ours in favor of theirs. If someone else's PR covers ours,
>   close ours with one neutral line.
> * **Well-reviewed PRs over issue discussions** (Thomas, 2026-11-03). We put our effort into small, well-reviewed
>   pull requests. We don't open issues or join issue discussions on things Thomas does not understand well himself,
>   or where we have little to add at that moment; an issue needs a verified bug or a question we can answer
>   ourselves. New issues need Thomas's OK. Past mistakes stay as they are (no GitHub Support requests to erase
>   them); the rules above prevent repeats.
> * **Thank for something concrete, never as a filler** (Thomas, 2026-11-16, replaces "always thank" of 2026-11-04).
>   Thank a maintainer or reviewer in one plain sentence when they did something for the PR, e.g. "Thanks for taking a
>   look!" on a close after their review. No reflexive "Thanks!" at the end of a reply that only reports what we did,
>   such as "Done: … is in #N." (rails/rails#59812, 2026-11-16). **No standalone thank-you comment after a plain merge** (Thomas, 2026-11-05, on rails/rails#59640). Every
>   new comment notifies the maintainer who merged, so avoid notification spam. A thank-you comment only when it is
>   worth a notification: the maintainer spent real time on the review, we went through several rounds, or they added
>   work of their own. For a small change merged quickly, react with 👍 on their comment or review instead, if they
>   left one; otherwise nothing.
> * **No "I" or "we" where the sentence works without** (Thomas, 2026-11-16): say what happens, e.g. "On Ruby master, X no
>   longer …, which showed up in Y's test suite." Where a person is needed, write "I", not "we": one account is one person.
> * **Closing comments:** thank where it is earned (see above), accept the point, leave one neutral fact for the record; don't belittle our result.
> * **Search before building:** open, closed and Dependabot PRs, issues, and earlier maintainer decisions in the
>   target repo (missed on 2026-11-03: cbor-ruby#31, tiktoken_ruby#130, ruby/ruby#16909).
> * **ZJIT ideas are free to take** (k0kubun on
>   [Shopify/ruby#1100](https://github.com/Shopify/ruby/issues/1100#issuecomment-6611201953): "It's free to take.
>   Unless there's a particular issue … that has an assignee or an active PR, feel free to work on any of the
>   ideas."). An idea is taken only if its own issue has an assignee or an open PR exists (e.g. ruby/ruby#18326 for
>   sendforward). A name in the assignee column of a tracker table (e.g. Shopify/ruby#1039's rows) also counts as taken:
>   check it before building.
> * **Rails doesn't take JIT workarounds** (skipkayhil closing rails/rails#59803 and #59811, 2026-11-15: "Let's fix
>   this in the JITs?"). A Rails change whose win comes mainly from how YJIT or ZJIT compile a construct (Symbol block
>   args, `!=`) goes to the JIT instead. Rails perf PRs need a clear win in the interpreter or in allocations on their own.
>   Thomas, 2026-11-15: JITs should handle these patterns, so each one becomes a ZJIT PR on ruby/ruby that cites the
>   closed Rails PR and the maintainer's comment as the pattern to optimize (ZNE1 for #59811, ZS1 for #59803). Where
>   someone already has a branch, the PR builds on it with their commits and authorship kept and credits them in the body.
>   GitHub's cross-reference links it from the Rails PR, so no comment goes there.
> * **YJIT is in maintenance mode** (XrXr on
>   [ruby#19664](https://github.com/ruby/ruby/pull/19664#pullrequestreview-5752852916); k0kubun on
>   [ruby#19671](https://github.com/ruby/ruby/pull/19671#issuecomment-6596469897)). JIT performance and
>   allocation-parity work targets ZJIT; YJIT gets correctness fixes only; YJIT findings go to
>   [yjit-leads](upstream/yjit-leads.md) and are not built. Our open YJIT PRs stay open and maintained (Thomas);
>   the maintainers decide on them.
> * **No data comments on others' burndown issues** (Thomas, 2026-11-25): our ZJIT-vs-YJIT app numbers on zjit-headline2 stay in docs/upstream/zjit-gap-census-2.md; nothing is posted on Shopify/ruby#1030 ("ist nicht von uns").
> * **Open PRs and issues anywhere: no pings** (Thomas, 2026-11-17, superseding the four-week ping): maintainers have
>   their own time. Closing only at a maintainer's request or when superseded.
>
> ### No comments on others' PRs without Thomas's approval (Thomas, 2026-11-04)
>
> We don't comment on other people's PRs or issues (measurements, reviews, suggestions, thanks) unless Thomas has
> explicitly approved that specific comment. Their PR description is theirs; what we measure about their work stays in
> our records. Orbs draft at most, and ask the coordinator, who asks Thomas. A benchmark comment on rails/rails#59141
> was deleted for this reason. Replies on our own PRs and issues are unaffected.
>
> Approved comments follow the style Thomas liked on rails/rails#57013 (2026-11-04): open with "Heads-up in case
> it's useful:", state the effect in one sentence, give the minimal repro, name an existing fix or PR if there is
> one, and stop. No thanks, no judgement of the work, no proposals beyond what was asked, no numbers that weren't
> asked for.
>
> **Exception: answers that were asked for** (Thomas, 2026-11-05). When someone asks us for an answer, a re-test or a
> data point, post it directly and promptly, without asking Thomas first, as long as it is reviewed and measured
> properly and helps constructively. Example: eightbitraptor's re-test request on ruby/ruby#17251. Everything
> unsolicited still needs Thomas's approval.
>
> ### Nothing internal upstream (Thomas, 2026-11-14)
>
> What we post upstream (PR bodies, comments, issues, review replies) contains only what helps the people there decide
> on that PR or issue. Things that only concern us or Lowrail stay in Lowrail: our held or unopened branches and fixes
> as comparisons, our queue, slots and caps, our review passes and reviewer names, internal IDs (K1, L3, F1, census and
> round numbers), orbs, and our process. Upstream numbers describe the upstream code (main, the PR, a release), with
> setup in neutral words ("35 Rails workloads", not "census 9"). Before posting, check every column, row, link and
> sentence: would the reader miss it if it were gone? If not, drop it. Example: on ruby/ruby#17251 a table with a
> column for our held GC branch was deleted the same day, and only the master and #17251 numbers were kept, as an
> update to our earlier comment there. PR bodies don't mention or link Lowrail (no footer since 2026-11-15).
>
> ## Pull requests
>
> * **Thomas can explain it first** (Thomas, 2026-11-03). Before a ruby/ruby PR or any issue opens, Thomas can say
>   in two or three sentences of his own what is wrong, what changes and why that is safe. I give him a short
>   explanation with a minimal example; the PR opens only when he can retell it. The agentic work (builds, numbers,
>   reviews) comes after that, not instead of it. Until Thomas lifts it, no new ruby/ruby PRs open at all
>   (2026-11-03): finished candidates are recorded in the queue, not opened (ruby/ruby-bench is not covered; a fix
>   for our own test that turns others' CI red is an approved exception, 2026-11-04). Open PRs and issues he can't
>   stand behind are closed with one neutral line.
> * **One concern per PR.** A ruby/ruby PR touches the VM, YJIT or ZJIT, never two of them (tekknolagi on
>   [ruby#19661](https://github.com/ruby/ruby/pull/19661#issuecomment-6607345199)).
> * **Cross-link interlocking changes in the body** (Thomas): one sentence with owner/repo (e.g. rails/rails#59557 ↔
>   ruby/ruby#19662), updated when the other side moves, never as an extra comment. Every cross-repo reference
>   carries owner/repo; link branches instead of naming them.
> * **ZJIT evidence in the tools' own format** (k0kubun on ruby/ruby#19680, 2026-11-04): raw `run_benchmarks.rb`
>   output and a ZJIT stats diff in diff format, leaving out diffs within noise; not tables of percentages.
> * **Restore and compatibility PRs name their callers** (Thomas, 2026-11-04): when a PR brings back or bridges
>   something main removed, the body says in a sentence or a short list who uses it (gem or app, with a line permalink),
>   so the PR doesn't stand alone.
> * **Maintainers can edit our PR branches** (Thomas, 2026-11-06): every PR from a fork opens with "Allow edits by
>   maintainers" on; `script/pr-queue open` sets `maintainer_can_modify=true`. Our forks hold no Actions secrets.
> * **Commits are few and clean, and the reasoning goes in their messages** (Thomas, 2026-11-06).
> * **Tests check behaviour, never implementation details** (Thomas, 2026-11-06). No allocation counts
>   (`GC.stat`), instruction counts, call counts or other internal-state assertions in upstream suites. A perf
>   change is shown by a benchmark beside the suite: the numbers go in the PR body or a linked Lowrail record, and
>   the commit message explains why the change is correct and why it has its shape. Add a test only when the change
>   touches behaviour a plausible regression would break. Example: our allocation test in sqlite3-ruby#758 was the
>   first of its kind in that suite.
> * **Unreleased upstream evidence** (for example ransack's main-branch spec) may be cited when the body says it is
>   unreleased.
>
> ### Playbook from the PR retrospective (2026-11-04)
>
> Adopted from [pr-retrospective](upstream/pr-retrospective.md), which has the PR evidence for each rule. The first
> three change earlier decisions and were approved by Thomas on 2026-11-04.
>
> * **Thomas owns the ruby/ruby review conversation** (Thomas). No LLM attribution, and only work he can explain in
>   every detail, as the ZJIT team asks ("stand behind your contribution as if unaided"). He answers reviews himself
>   or approves every answer before it is posted. This is the precondition for lifting the ruby/ruby stop.
>   Update (Thomas, 2026-11-04): the coordinator may post focused, reviewed replies and body updates on ruby/ruby
>   himself and tells Thomas afterwards, each with a short explanation Thomas can retell.
> * **Ask on the tracker before ZJIT design changes** (Thomas). Profiling, speculation, invalidation, recompile
>   policy, new per-ISEQ state, new HIR instructions, or more than about 150 lines: first a Shopify/ruby issue with
>   one concrete ask and the data, then a PR once the team says go. This narrows "well-reviewed PRs over issue
>   discussions" for ZJIT design.
> * **Gems: check maintainer activity and the repo's idioms before building** (Thomas). The cap of 2 unanswered PRs
>   per repository is under [Submission queue](#submission-queue-2026-11-03).
>
> * **Pace on ruby/ruby** (once new PRs are allowed again): at most 2 new PRs a week, the next only after a maintainer
>   has responded to the previous one, one PR per finding.
> * **A ZJIT performance PR needs a run_benchmarks.rb effect outside A/A**, unless the team asked for the change or it
>   removes a permanent exit.
> * **Evidence is one base / A/A / head comparison**, only the stats that move, with under about 120 words of prose.
> * **Show the mechanism** (HIR or the changed path) on the real call shape and on the smallest common input, not
>   only on the input that benefits most.
> * **No follow-ups to a fix a maintainer called narrow, and nothing in code a maintainer is reworking.** The search
>   before building includes recent maintainer commits and PRs on the same functions.
> * **Answer review with the change or one named blocker**, not a menu of options.
> * **Closing comments don't reopen decisions**: the reason, a thank-you only where it is earned, nothing more.
> * **Tests test one thing**, plus asserts on the invariants the change relies on.
> * **Report zjit_alloc_bytes** for any new per-ISEQ or per-profile state.
> * **Rails:** keep the pattern (small, obvious, numbers from real apps). Drop or simplify L2 candidates and any that
>   need more than two exactness rounds.
>
> ### PR descriptions (Thomas, 2026-11-03 to 11-05)
>
> Thomas: "Beschreibungen könnten etwas kürzer sein, weniger Wall of Text" (11-04), and on ankane/blind_index#62:
> "geht viel besser und kürzer und für Menschen geschrieben. Das Test-Zeugs etc. braucht keiner" (11-05). Before
> that, tekknolagi on [Shopify/ruby#1058](https://github.com/Shopify/ruby/issues/1058#issuecomment-6613994853):
> "This LLM shorthand output may be readable to you … but it is not for us." A maintainer should get the point in
> a few seconds, without having seen our notes. If it reads like a report, it is too long.
>
> * **Shape.** The title says what changes. The body has two or three short paragraphs, usually 50–120 words:
>   1. What breaks or is wasted, where, and why, with one concrete example (the call, the error).
>   2. What the change does and why it is safe: released versions and existing callers behave as before. Add the
>      one boundary a reviewer would ask about only if users can hit it, in one clause.
>   3. Only for compatibility and restore PRs: who is affected, with line permalinks.
> * **Numbers.** A perf PR gets one small before/after table, whose heading says what was measured (for example
>   "Objects and Callgrind instructions per call, Ruby 4.0, no JIT"). Instructions are never called time. A/A
>   values, methodology, ruby-bench placement and other Rubies stay in the record. A correctness PR has no numbers.
>   Table cells stay short (a name, a number); causes and explanations go in the prose above the table, never in a
>   column (Thomas, 2026-11-15, on #59812).
> * **Leave out:** test-run and suite counts, commands, SHAs and pins, which Rubies or databases were tried, review
>   history, rejected variants, differential sizes, private or `:nodoc:` override boundaries, "this is not a speed
>   claim". The diff shows the tests. If a maintainer asks, the answer goes in a reply.
> * **Language.** Full sentences and plain words. No internal labels (B, R, C1), arrows, shorthand, stacked
>   qualifiers, headings, checklists or bold. Say it as you would to a colleague at the next desk.
> * **Fixed parts.** A stacked PR starts with "Stacked on #N, which should merge first; only the last commit (`sha`) is
>   new here." Interlocking changes get one cross-link sentence with owner/repo. **No footer** (Thomas, 2026-11-15:
>   cleaner without). How
>   we found it goes in the text in a clause, e.g. "While profiling a few Rails apps, …", and the body says above all
>   why it matters to the reader. No link to Lowrail; if a maintainer asks for the data, link the record in a reply.
>   Redmine tickets are links: [Bug #N](https://bugs.ruby-lang.org/issues/N), since GitHub doesn't link "Bug #N"
>   (Thomas, 2026-11-16). ZJIT evidence uses the tools' own format (see above). No AI
>   disclaimer, except where it matters, as on #1058. An earlier PR of ours is cited by reference with what it tried
>   to do, not as "My #N" (Thomas, 2026-11-15, ruby/ruby#19909; #19912 is the example).
> * **Review.** Sol checks every sentence against the record and reads the body as an outsider would. Fixes are made
>   by cutting, not adding. A body that needs more than about 150 words to be honest usually means the change is too
>   big or not yet clear; split or simplify the change instead.
> * **Examples:** ankane/blind_index#62 and activerecord-hackery/ransack#1795 after the 11-05 rewrite, and the rails/rails
>   drafts #59661–#59677 as posted on 11-05 (Thomas: "sehen alles sehr gut aus … in dem Stil können wir weitermachen").
>
> ### No unnecessary code comments in upstream PRs (Thomas, 2026-11-10)
>
> Superfluous comments read as AI slop. byroot on #59555 (2026-11-05), on the comment above our `Array#index_with`:
> "This isn't something that should be surfaced in Rails docs. it's an implementation detail. If anything that
> specialized version could be `:nodoc:`. I don't mind AI PRs, but please read them and curb their tendency to spew
> tons of comments." A standing rule for every upstream PR:
>
> * **A code comment stays only when a reader would otherwise undo or misread the code**, and only where that file's
>   maintainer would keep one (Thomas, 2026-11-18). Then it is one short line that says why, not what, in the file's
>   own style, and the diff keeps the comment density of the surrounding upstream code.
> * **No comments that** restate the code, narrate the change, mention the PR, the benchmark or the measurement, or
>   explain what was removed. Those, like explanations of cost, Ruby internals or the regression and why a change is
>   equivalent, belong in the commit message, the PR body or the Lowrail record.
> * **No comment directly above a public or documented method** unless it is meant as API docs. RDoc publishes it.
>   Internal specializations and helpers get `# :nodoc:` on the `def` line instead (as Rails does for
>   `Hash#compact_blank`), unless the enclosing class or module is already `# :nodoc:`.
> * Reviewers asking for "a comment so nobody deletes this" doesn't override this: prefer a test that fails
>   when the line is removed, if it is a behaviour test; for a perf-only line the commit message carries the reason.
> * **Tests and benchmark files count too.**
> * **Reviewers check it on every pass.** claude-code and Sol look at every added comment line; a superfluous comment
>   is a required change (`changes`), not a nit.
> * Before a queued branch opens, check its added comment lines against these rules.
>
> ### Line permalinks for callers (Thomas, 2026-11-04)
>
> Every caller we cite in a PR body, issue or ledger record links to the exact line, so a reader can check the claim in
> one click.
>
> * Use a **commit-SHA permalink** (`blob/<sha>/path#L42`), never `blob/main`; a branch link drifts as soon as the file
>   changes. For a gem, take the commit behind the tag of its **latest released version** and name that version in the
>   link text; if the gem has no tag, use the release's "Bump to x.y.z" commit or the gem's source on rubygems.org.
>   For an app without releases, use the default branch's current SHA and name the branch.
> * Also check the gem's default branch: if the call is already fixed there, say "fixed on main, unreleased" instead of
>   calling it a break.
> * Quote the line exactly as it appears at that SHA, or mark the quote as shortened.
> * Before posting, fetch each file at the linked SHA and confirm that the linked line contains the quoted call.
>
> ## When Rails restores a private API, and other open calls (decided 2026-11-04 at Thomas's request)
>
> * **Restores.** Public API removed without a deprecation: restore it, deprecated if the new name is better. Private
>   or `:nodoc:` API: restore it only when all three hold, otherwise fix it in the gem or app that uses it:
>   1. the removal is **unreleased**, so a restore costs maintainers no new compatibility promise,
>   2. **several real callers** (released gems or apps, cited with permalinks) break, or one large one breaks
>      silently or wrongly, and
>   3. the restore is **small** and keeps the change's purpose: an alias, a signature, not a
>      revert of the feature.
>   The PR says openly that the API is private and names the callers. Private
>   breakage that fails any of them (build_bind_attribute, `_prefixes`, Vary changes) is record-only, or goes to the
>   gem or app when the fix there is small and the maintainers are active.
> * **No deprecation shims for internal API** (this rule wins over the restore rule above; Thomas, 2026-11-25) (matthewd closing #59663, 2026-11-06: "We don't deprecate internal
>   APIs. That's what internal means."). Private or `:nodoc:` breakage gets fixed in the gem or app that relies on
>   it. Rails gets a fix only when Rails itself is wrong, not a deprecated restore.
> * **rspec-rails release:** no issue for now. Ask once a Rails 8.2 beta is out, because then its unreleased Rails-main
>   fixes block real users.
>
> ## Submission queue (2026-11-03)
>
> Every candidate gets one file in [bench/upstream/pr-queue/items](../bench/upstream/pr-queue/items) once its branch
> and body exist (format and states in its [README](../bench/upstream/pr-queue/README.md), 2026-11-05): title, the
> body exactly as posted, impact, rank by effect and breadth, and every review pass with the head it reviewed. It opens
> only when its repo has room, strongest first, through `script/pr-queue open`, which refuses unless the gates below
> pass on the current head. A candidate made moot upstream moves to `superseded` or `closed` with a note.
>
> * **Ownership check before opening** (2026-11-25): TA1 duplicated czj's open PR, which our search missed but which
>   cross-referenced the PR that introduced the regression, and ZS1 overlapped commits on a maintainer's branch. Every
>   item records `introduced_by` and `tracker` where they exist and runs `script/ownership ID`; `script/pr-queue open`
>   refuses without a check from the last 3 days.
> * **rails/rails: only the most urgent findings open** (Thomas, 2026-11-05 night, with 22 of ours open): until our
>   open count is clearly lower, a new Rails PR opens only for an unreleased regression that breaks widely used apps or
>   gems, or a change that measurably moves whole requests. Everything else waits in the queue as reviewed or held.
>   The tool cap is 25 (Thomas, 2026-11-25; 22 from 2026-11-05 until then), so `open` refuses until one closes or
>   merges; above that, ask Thomas.
>   Keep each PR small.
>   Open PRs that fix older, already released bugs stay open: they aren't closed to free a slot
>   (Thomas, 2026-11-25, keeping #59617 and #59611 open).
> * **rails/rails opens ready, not as draft** (Thomas, 2026-11-27, after rafaelfranca asked on 2026-11-26 not to open
>   PRs that aren't ready, since drafts notify him, and enabled draft counting under the 15 cap). A Rails PR opens only
>   when every review pass approves the exact head and there is room under 15 open, and it opens ready for review
>   (`script/pr-queue open ID` without `--draft`). The waiting line stays local in the queue, never as GitHub drafts.
>   (Replaces the 2026-11-05 rule that opened Rails PRs as drafts.)
> * **Every upstream PR opens as a draft, and only Thomas marks it ready** (Thomas, 2026-11-05 night; replaces the
>   coordinator marking Rails drafts ready). Agents may open reviewed items as drafts in any repo with room, with every
>   pass on the exact head; rails/rails is the exception above; neither the coordinator nor W1 runs `script/pr-queue ready`.
> * **ruby/ruby:** at most 10 of our PRs open, counting all of them (VM, ZJIT, YJIT, backports) (Thomas, 2026-11-04).
>   We have to get better at ruby/ruby PRs first, so none open for now, not even under the cap. The ones
>   already open stay open unless there is a reason to close one and report it as an issue instead; such a close is
>   proposed to Thomas with the reason. The previously recorded slots (GC pool-budget fix, lead 3, Z13's top lead,
>   Shopify/ruby#1064, #1065, #1091, #1058) stay in the queue and do not open.
>   Exception (Thomas, 2026-11-14): ZJIT lead 3 (receiver classes missing from a polymorphic send's profile) goes
>   upstream as a PR once built and reviewed, after the "Thomas can explain it first" step. The script's ruby/ruby
>   cap is the 10 above; the moratorium holds for every other item.
> * **gems:** at most 2 of our PRs without a maintainer response per repository (Thomas, 2026-11-04; no limit before).
>   **ruby/ruby-bench** is exempt (Thomas, 2026-11-05): independent, reviewed PRs can open side by side, without waiting
>   for a response to an earlier one.
> * **Stacked PRs open right away** (Thomas, 2026-11-05): a PR that builds on another of ours opens without waiting.
>   Its body starts with "Stacked on #N, which should merge first; only the last commit (`sha`) is new here.", and
>   #N's body links back to it. Once #N merges, rebase the stacked PR so its diff shrinks to its own change. GitHub's
>   native stacked PRs need both branches in the base repository, so they don't work from our fork. Reason:
>   ruby-bench #567 carried #566's commit, #567 merged first, and #566 became an empty squash commit.
> * **Keep open PRs mergeable** (Thomas): resolve conflicts promptly and keep CI green where the failure is ours
>   (show unrelated failures fail on base when asked). Don't force-push without a conflict, a requested change or a
>   failure of ours, because each push notifies reviewers and reruns CI.
>   Standing OK (Thomas, 2026-11-18): when only CHANGELOG files conflict, the coordinator may run
>   `script/pr-queue rebase ID --push` on an open PR without asking first.
> * **Guards in the target repository's idiom** (Thomas, 2026-11-18): a guard uses the target repository's own idiom
>   and protects the documented contract and real callers, not arbitrary objects outside it. When we accept a
>   difference outside the contract, the body says so in one sentence. Sweep:
>   [guard-simplification-2026-11-18](upstream/guard-simplification-2026-11-18.md).
>   Ours have been too elaborate (Thomas, 2026-11-18): every builder and reviewer checks each guard against what a
>   maintainer of that file would have written and drops what they would have left out. A guard stays only for a real
>   caller, a documented case, or a correctness or safety property (such as the ASCII check in RK3 or keeping html_safe
>   intact); "exactly like before for any object" is not a reason. A review lists each surviving guard with its reason.
>
> ## Evidence and measurement
>
> * **Ruby pin 4.0.9** (Thomas, 2026-11-03) for the census and Rails PR evidence; 4.0.8 and 4.0.9 are bugfix and CVE
>   releases. Never compare across pins; every A/A and every main-versus-branch pair runs on one pin. Open PR bodies
>   with 4.0.7 numbers stay; they name their Ruby.
> * **4.1 is measured on pinned Ruby master, SHA recorded** (2026-11-03): boot, interpreter, YJIT and ZJIT
>   allocations with A/A, on the same build as the ZJIT pass. 4.1.0-preview1 was dropped: it predates our merged
>   Ruby PRs, its regressions may already be fixed on master, and fixes land against master. When 4.1.0 ships the
>   routine cell moves to 4.1. Cells and cadence: [measurement-matrix](upstream/measurement-matrix.md).
> * **Every census adds a ZJIT stats pass on master.** ZJIT stats on apps need `--zjit-exec-mem-size=512
>   --zjit-mem-size=1024`, and `compile_error_out_of_memory` must be 0 in every run before a counter is reported.
> * **Every new ZJIT lead is written down** (Thomas, 2026-11-03), wherever it turns up: a census, a review, a PR
>   build, a side exit seen in passing. Add it to the
>   [lead queue](upstream/zjit-iseq-leads.md#queue-which-leads-are-free-2026-11-03) with the fallback reason or exit,
>   a repro or the app and site, counts per op and on ruby-bench where known, and whether it is free or taken. An
>   unmeasured lead goes in too, marked unmeasured. Nothing is posted upstream for it. A lead goes upstream as a PR
>   when we can build it. An issue is opened only for a correctness bug (crash, wrong result, interpreter/JIT
>   divergence) with a minimal repro, which we file even if we also fix it (like Shopify/ruby#1101). Performance
>   leads never become issues on their own.
> * **Raw data is committed or archived before a worker reports done** (2026-11-25): four times a number in a body
>   couldn't be replayed because its stats, dumps or captures lived only in an archived orb. A worker thread commits its
>   raw data to Lowrail, or a compressed archive of it, and lists the paths in the item's `evidence:` before it
>   reports done; `script/pr-queue status` flags a reviewed or later item whose body has numbers and no such path.
> * **Where claims come from.** Callgrind instruction counts with fixed heap and A/A are primary
>   ([bench.md](bench.md)). App pages find sites but can't price them (A/A up to ±7%). ZJIT speed claims come from
>   ruby-bench with A/A.
> * **Every Rails candidate also reports its micro on master × ZJIT** (pinned build, A/A), or says its path doesn't
>   run on 4.1. The report goes in the record; the body names no other Ruby (see Leave out under PR descriptions;
>   2026-11-14, after AB1's reviews disagreed). A ZJIT loss blocks it until explained; #59557's `index_with` lost under ZJIT although it only
>   changed allocation. Rails changes made only for ZJIT need a win of their own on the Ruby pin.
>
> ### Benchmark tables in the project's own format (Thomas, 2026-11-14)
>
> Thomas liked ruby/ruby#19899's table: the project's own benchmark, run with the project's own tool, in the format its
> maintainers use. Bodies lead with that where one exists. For ruby/ruby that means an existing `benchmark/*.yml` (or a
> new small one) through `make benchmark ITEM=… COMPARE_RUBY=… OPTS="--repeat-count 10"`, with the compare-ruby and
> built-ruby version lines and benchmark-driver's table, and the older release on the same machine in one sentence when
> it shows the regression closing. For Rails and gems, a short benchmark-ips (or benchmark-driver) script in the body
> with its before/after output, as Rails PRs usually show. Runs are on one pinned core, best of N, and the record keeps
> the raw output and an A/A of the same setup. Callgrind stays the tool that finds and attributes a change; in the body
> it is one supporting line or a small table only when it shows something the wall-time table can't (objects, a
> JIT-only path). Wall time is measured on orbs; Thomas's Mac was tried as a quieter machine on 2026-11-14 and gave
> ±4.5% A/A while in use, so it isn't used.
>
> ### Realistic sizes upstream (Thomas, 2026-11-14)
>
> Bodies and comments cite only sizes an app plausibly has: a few to about 20 params, tens to about 100 columns,
> values of ordinary size. The size sweep that DECISIONS asks for (up to ≥ 1 MB, thousands of entries, 300 columns)
> proves no blow-up and stays in the record; the body may say in one clause that larger inputs were checked, but it
> puts no unrealistic row in a table and claims no number for one. Example: rails/rails#59804 first showed 2,000
> params and a 1 MB value; both rows were cut the same day.
>
> ### Learnings from byroot's follow-ups (2026-11-10)
>
> byroot reverted [#59584](https://github.com/rails/rails/pull/59584) in [#59713](https://github.com/rails/rails/pull/59713)
> and simplified [#59640](https://github.com/rails/rails/pull/59640) in [#59714](https://github.com/rails/rails/pull/59714),
> both on 2026-11-09. What went wrong in our process, and the rule each one now adds:
>
> * **#59584 was measured only where it wins.** Every variant (five `include?`, amatsuda's direct checks, the final
>   guard) was priced on a 19-byte object, an 11-column record and a short document; the largest input in the record
>   was 4 KB. The change adds up to three extra full scans before main's single `gsub!`, so its cost grows with
>   document size and memory bandwidth, and that case was never in the matrix. Three reviewer-driven reshapes reused
>   the same small inputs, and none of our review passes asked for a larger one.
>   → **Size sweep for any change to work proportional to input length** (string scans, escaping, parsing,
>   encoding, copying): small, typical, and one input well past the last-level cache (≥ 1 MB), each with the
>   character or match absent, early and late. Report the worst row in the body, not only the common one. A change
>   that adds passes over the input must show the large row.
> * **#59584's path is gone on the next Ruby.** Our own record said Ruby 4.1 takes `tr!` and "makes it moot", and
>   escaping was 0.4–0.6% of samples in the census apps. A small gain on a path that disappears on the next release,
>   owned by a maintainer who just rewrote it, was not worth a PR.
>   → **Lifetime and reach in `impact`:** say whether the path still runs on Ruby master and Rails main; if it
>   doesn't, open only with a large measured win on current releases.
> * **Review prompts asked whether the change was right, not where it loses.** → Every perf review prompt asks the
>   reviewer to construct the input that makes the change slowest (size, position, content) and to measure it.
> * **#59640 patched a part of the key that wasn't needed.** We made `self.class.name` nil-safe; byroot asked why the
>   class name was in the key at all, since `object_id` is unique, and deleted it. Our minimal fix kept existing
>   behaviour (named stores' keys) without asking whether that behaviour mattered.
>   → **Before patching a failing piece, ask whether it can go.** If the value it contributes isn't observable or
>   relied on, propose removing it, and name the smaller option in the body when we keep the conservative one.
>
> ## Review gates
>
> * **Adapter changes run `script/min-versions` before review** (2026-11-25): Active Record adapter or schema changes run their tests on the oldest supported SQLite (and a middle one), PostgreSQL, MySQL and Ruby, base versus head ([usage](upstream/ar-adapter-suite.md#oldest-supported-versions-2026-11-25)). E2 passed several reviews and broke only on SQLite 3.35/3.36.
> * **Reviews of our own safety guards go to Anthropic models** (2026-11-25): the cyber-safety checks of GPT-6.1 Sol and GPT-6 Astra both stopped lowrail-profile confirm reviews that were asked to find ways around its write and production guards. Such reviews run as thermos-opus or thermos-fable and are framed as checking each fix against the original repro; reports stay plain and keep repro detail in the reviewing thread.
>
> ### The coordinator decides when a review runs (Thomas, 2026-11-18)
>
> Thomas: "entscheide einfach selbst wann ein review nötig ist und lass es ausführen". The coordinator decides which
> passes a head needs (a full claude-code pass, a short confirm pass after a small fix, Astra, thermos, or a waiver
> such as RBW1's thermos waiver for a mostly generated app) and starts them without asking. The item's note records
> the choice and why. This does not change what needs Thomas's approval upstream: posting, opening and pushing to open
> PRs still need it unless he has approved that action.
>
> ### Thermos on Sol is the default review; Opus 5.5 instead of Claude Code (Thomas, 2026-11-18)
>
> With the Claude subscription linked, Amp runs every Claude model through the Claude Agent SDK on that plan, so an
> `external-agent:claude-code` thread and an `anthropic/claude-opus-5-5` thread use the same model, tools, guidance
> and billing. New build and review threads therefore run as plain Opus 5.5 (Fable 5.2 where a risky question needs
> it). The default review of a head is now a `thermos` review in its own GPT-6.1 Sol thread (`openai/gpt-6.1-sol`,
> served by the ChatGPT subscription): correctness/security and maintainability in parallel, plus the body, comment
> and commit message sentence by sentence. Its pass is recorded as `reviewer: thermos-sol`. The coordinator adds an
> Opus pass where a second reviewer helps (claims-heavy bodies, measurements) and Astra on `risky` items. Passes
> already recorded as `claude-code` keep counting. Every Sol review thread runs at effort `xhigh` (Thomas, 2026-11-18,
> raised from `high`; the default is medium). A head that answers a maintainer's review comments gets an intensive Opus
> review (`thermos-opus`) next to `thermos-sol`, both on the same head, and Thomas sees the reply drafts before they
> are posted (Thomas, 2026-11-18). Opus 5.5 threads get `high` for reviews, exactness work and hard builds, and `medium` where
> the coordinator judges it enough, such as record updates, reruns of known measurements and small follow-ups.
> OpenAI's provider refused the TN2 review (a segfault) as possible cybersecurity content, so crash and memory-safety
> fixes get their thermos review on Opus 5.5 (`reviewer: thermos-opus`).
>
> Models (Thomas, 2026-11-17): Astra means GPT-6 Astra (`openai/gpt-6-astra`).
> Sol reviews stay on GPT-6.1 Sol (Thomas, 2026-11-25): GPT-6.2 Sol's safety check stopped a JIT review as possible
> security work. Fable (`anthropic/claude-fable-5-2`) may be used wherever it helps (Thomas, 2026-11-25), such as hard
> design rounds or an extra review of a large change. A thermos review on Fable is recorded as
> `reviewer: thermos-fable` and counts where a `thermos-opus` pass does.
>
> ### One detailed review instead of two (Thomas, 2026-11-17)
>
> Thomas: "lieber ein detailliertes review als 2". The claude-code and Opus passes both ran on Opus and duplicated each
> other (FB1 got the same must-fix from both). From now on one thorough claude-code pass on the current head is the
> required review; it covers what the Sol/stand-in slot covered (exactness probe, every body sentence, the commit
> message). Astra on `risky` items and thermos above 200 changed lines stay as before. Passes already recorded keep
> counting.
>
> ### Opus and Fable stand in for Sol and Astra (Thomas, 2026-11-14; temporary, pending Thomas)
>
> Until Thomas says otherwise, reviews run on Claude Opus 5.5 in independent Claude Code orbs instead of Sol, because
> Opus has more rate limit free; specific risky items get Claude Fable 5.2, and the coordinator may also commission a focused Fable review of one
> question (for example security or exactness) whenever it helps (Thomas, 2026-11-14). A pass recorded as `reviewer: opus` or
> `reviewer: fable` fills the slot Sol fills, and Astra's on a `risky` item. It counts only with its orb's thread ID in
> `orb`, which must differ from the `orb` of the claude-code pass on the same head and from any other stand-in counted
> with it, so every slot keeps its own reviewer. Sol and Astra passes count as before.
>
> ### Review rounds before anything opens (Thomas, 2026-11-05)
>
> Every upstream PR, issue or comment draft goes through as many review rounds as it needs, on its **current head**.
> Besides the detailed review above (the thermos-sol pass, or the claude-code pass it replaced):
>
> * Astra in addition for correctness changes on hot paths, Ractor/thread or frozen-object semantics, and anything a
>   maintainer has pushed back on before.
> * `thermos` for larger diffs (several files or a new mechanism).
>
> Every confirmed finding is fixed and the changed part reviewed again; the round ends when a pass has no must-fix.
> A head change after the last pass means another pass. An item is `reviewed` only when the detailed review (thermos-sol or claude-code), Astra
> when `risky`, and thermos when the diff has more than 200 changed lines each approve (no must-fix) on its current
> `head`; `script/pr-queue open` and `ready` check this and refuse otherwise.
>
> ### Primary review
>
> Before the queue, every candidate passes an independent Thermos review on both rubrics (correctness,
> maintainability): GPT-6.1 Sol for Rails and gems, GPT-6 Astra (`gpt-6-astra`) for ruby/ruby.
> Since thermos-sol became the default review (2026-11-18), Rails and gems get thermos-sol as their primary review;
> ruby/ruby heads keep the Astra Thermos review as well (Thomas, 2026-11-25).
>
> ### Exactness checklist
>
> Every orb runs this list against its candidate with a differential harness before review, and its report says
> which items it checked:
>
> 1. Singleton methods on arguments and intermediate results, including private ones, `extend`, prepended modules
>    and `method_missing`/`respond_to_missing?`; `instance_of?` does not exclude them.
> 2. Subclasses of Hash, Array and String with their own `to_a`, `each`, `map`, `merge`, `[]=`, `include?`, `gsub!`.
> 3. Implicit conversions (`to_ary`, `to_a`, `to_s`, `to_hash`), public and private, with call counts.
> 4. Every call the change adds on a user-supplied object (even `equal?`, `force_encoding`) and every call base made
>    that the change skips (e.g. a `gsub!` that raises on a frozen String).
> 5. Results returned by user code are copied as base did, never adopted as an accumulator.
> 6. Mutation during conversion or iteration (live Hash vs snapshot), and fibers suspended there.
> 7. Frozen receivers, arguments and results; exception class and message.
> 8. Load order and standalone `require`; configuration read before vs after the work, as in base.
>
> Accepted without a fix, unless the change is escaping or SQL safety: global redefinition of core methods,
> overrides of private (nodoc) methods, reaching internal Arrays through ObjectSpace.
>
> ### Extra adversarial Astra round for critical changes (2026-11-03)
>
> Critical changes get a second round after the primary approves: Astra for Rails and gems, Sol for ruby/ruby, with
> an adversarial brief. It tries to break identical behavior with inputs, overrides, prepends, threads, reloading and
> error paths, runs them where it can, and reports only demonstrated differences. **Critical:** escaping or other
> security boundaries, connection or transaction handling, record loading and typecasting, caching or memoization,
> thread or fiber state, VM/JIT code. A critical candidate is ready only after both rounds.
>
> ### Replies to value challenges
>
> A reply to "is this worth it" or any other pushback is drafted, checked once for facts and tone, and shown to
> Thomas before posting.
>
> ### Claims are checked, behaviour changes are probed (Thomas, 2026-11-14)
>
> Three false claims were written in one week. The [ruby/date#199](https://github.com/ruby/date/pull/199) body said
> `Date < NaN` raises `ArgumentError` "as for Integer", but `1 < Float::NAN` returns false (jeremyevans). The
> ruby/bigdecimal#562 body said no caller of the Integer conversion modifies its result; two do, for nonzero values.
> The rails/rails#59628 draft comment named ridgepole as broken, but ridgepole 3.2.8 guards on the Rails version.
>
> * **Every factual claim in a PR body or comment is backed by a command the reviewer ran or a link the reviewer
>   opened**, recorded in the pass. A claim nobody checked is cut, not softened.
> * **A pass on a behaviour change includes a differential probe of old against new** across input types, including
>   subclasses and duck-typed objects, and checks the documented return contract (`<=>` returns -1, 0, 1 or nil).
>   date#199 is the example: a probe of `<` with NaN shows that Integer, Float and BigDecimal define their own `<` and
>   return false, while Comparable-based classes such as Time and Rational raise.
>
> ### Readability gate (L0–L3)
>
> Thomas, 2026-11-03; rated as part of the primary review's maintainability rubric. L0: no harder to read; opens if
> exact and measurable. L1: slightly unusual but clear at once; needs a per-call CPU gain outside the A/A. L2:
> noticeably more complex (a new helper, lazy arrays, copied internals); needs an effect measurable in an app or on
> ruby-bench. L3: a duplicated method, a Ruby-version branch, index loops, or code that needs comments; don't open.
> ruby/ruby additionally needs a measurable ruby-bench effect or a correctness repro (#19488 and #19625 were closed
> for lacking one).
>
> Readability checks added 2026-11-04 (Thomas: "always watch for readable code"), after #59608's first shape
> reassigned a variable inside an `unless`:
>
> * **Describe it out loud first** (Thomas). Before any review, the author writes the changed code as plain sentences,
>   one per line or branch, as if reading it to a colleague ("take the current formats; if the template's single
>   format already leads them, keep the list as it is, otherwise put it in front"). If a sentence comes out awkward,
>   needs "except" or "unless also", or can't be said without naming a variable twice, refactor the code until the
>   description is simple, then measure again. The fastest form isn't required: a readable form that keeps most of the
>   gain wins. The final description goes into the review record and, shortened, into the PR body.
> * **Cold read.** A reviewer who hasn't seen the change states in one sentence what each branch does and why each
>   condition is there. If that takes a second try, rewrite before opening.
> * **Shape checklist.** Each case gets its own branch, with no reassignment inside a conditional modifier and no
>   ternary longer than one short line. Sentinel or identity checks (`equal?`, placeholder values) get a one-line
>   comment saying why. No new name used only once. The diff reads like the surrounding code.
> * **Numbers as a signal, not a gate.** Record the change in `flog` score and RuboCop `Metrics/*` (ABC size,
>   cyclomatic and perceived complexity) for each touched method, before and after. A rise needs a sentence of
>   justification in the review. These numbers miss shape problems, so they never replace the cold read.
>
> ### Correctness fixes: readable first (2026-11-04)
>
> Thomas: for bug and correctness fixes, no code golf. The fix is written as readable and idiomatic as possible,
> in the shape a maintainer would write it. Performance is a side note: measure only to rule out a clear slowdown on
> a common path, never to choose between two correct shapes, and keep the numbers out of the body (see above). The
> L0–L3 performance bars don't apply; the cold read and the shape checklist do. Correctness findings that come up
> along the way get their own PRs.

## Condensation of 2026-12-21

Thomas approved slimming Lowrail down on 2026-12-21. The review and model rules became one Required passes section,
the newest rule winning where they disagreed. What needs Thomas did not change. Every rule dropped or merged, with
the reason and the wording it had:

### Review gates: The coordinator picks the reviewers, Required passes, Beyond the floor, Models, The reviewer runs on the other model

Merged into one Required passes section. Newest rule wins (Thomas, 2026-12-21): the reviewer runs on the other model in its own thread, so the default `thermos-sol` reviewer (2026-12-01), the coordinator picking reviewers and models (2026-11-18, 11-27), Astra as 'the other regular reviewer' and last pass (2026-12-14), Opus as 'the regular Claude reviewer' (2026-11-27) and 'the other OpenAI models review' (2026-12-14) are superseded. Sol, Fable, Gemini and Opus (where OpenAI's checks stop a review, crash and memory-safety fixes, our own guards) remain as extra passes, still the coordinator's call. The 'Focused reviews' bullets (2026-11-30) are kept in shorter form. The Sonnet trial's 'decide after a week' has passed without a recorded decision; the trial wording stays. The 200-line thermos rule stays (script/pr-queue enforces it), now on the other model.

> ### The coordinator picks the reviewers (Thomas, 2026-11-18 and 2026-11-27)
>
> The coordinator picks the reviewers, models and instructions that fit each head best (a full pass, a short confirm
> after a small fix, an adversarial brief, a second or third reviewer, a thermos waiver for e.g. a mostly generated app)
> and starts them without asking; the item's note says which and why. What matters is the end result. What needs Thomas
> upstream is unchanged.
>
> ### Required passes
>
> Every upstream PR, issue or comment draft gets as many rounds as it needs on its **current head**. Each confirmed
> finding is fixed and re-reviewed; a round ends with a pass without must-fix; a head change means another pass. Items
> enter the queue at `built`; an item is `reviewed` only when the floor below approves its current `head`, and
> `script/pr-queue open` and `ready` refuse otherwise. The fixed floor, in every repository:
>
> * **One model review, then Thomas** (Thomas, 2026-12-01): the coordinator picks the one reviewer that fits the item,
>   recorded under its name. Default `thermos-sol` (`thermos` in its own GPT-6.2 Sol thread, `openai/gpt-6.2-sol`,
>   effort `high`: correctness, exactness probe, maintainability, and the body, comments and commit message sentence by
>   sentence). `opus` or `thermos-opus` where OpenAI's checks stop a review, for crash and memory-safety fixes, for our
>   own safety guards, and for anything a Sonnet thread produced. Astra (`openai/gpt-6.3-astra`) is the other regular
>   reviewer (Thomas, 2026-12-14): use it often, above all as the last pass before anything opens upstream. `fable`
>   where the coordinator wants a special pass. Diffs over 200 changed lines (or several files, or a new
>   mechanism) need a thermos pass as that review. Then Thomas reviews by hand; `script/pr-queue open` and `ready`
>   need an approving model pass and a `thomas` pass on the current head. Every brief keeps the relevance and currency
>   check of every project the text cites ([Pull requests](#pull-requests)).
> * **Focused reviews, fast turnaround** (Thomas, 2026-11-30):
>   * The builder runs the exactness checklist, probe and suites before the first review and hands over their
>     receipts. Reviewers check those receipts and attack the risky parts; they don't redo what the receipts show.
>   * Each brief names the change's risk in one or two sentences and asks for a verdict within about 45 minutes,
>     longer only for builds the review must run itself (a Ruby or Rust build).
>   * One round finds the whole class: when a reviewer finds a bug, it searches for every instance of that pattern in
>     the same pass, not one per round.
>   * Must-fixes come with exact replacement code or text. Adopting a replacement verbatim needs no second round from
>     the reviewer who wrote it: its verdict carries to the new SHA when the change since the reviewed SHA is only its
>     replacements, word for word, and the lead records both SHAs. Any other change is a later round. Nits never block
>     and get no re-review.
>   * Later rounds go to the same review thread as a delta (diff and changed text since its approval). The reviewer
>     checks the delta and what it touches, not the whole item again. Review threads stay unarchived until the item
>     opens or the text is posted.
>   * Text-only reviews (bodies, comments, replies) check claims against the kept data and the DECISIONS text rules,
>     nothing else.
>
> Beyond the floor:
>
> * **Opus is the regular Claude reviewer; Fable is for special reviews** (Thomas, 2026-11-27): Fable has its own quota
>   per Claude account, for hard investigations, deep design or exactness questions and special reviews.
> * **Active Record adapter or schema changes run `script/min-versions` before review** (2026-11-25): their tests on the oldest supported SQLite (and a middle
>   one), PostgreSQL, MySQL and Ruby, base versus head ([usage](upstream/ar-adapter-suite.md#oldest-supported-versions-2026-11-25)).
>
> Models (Thomas, 2026-11-17 to 12-14): Sol is GPT-6.2 Sol (Thomas, 2026-12-08; was 6.1) at `high` (2026-12-01; was `xhigh`); Astra is GPT-6.3 Astra
> (`openai/gpt-6.3-astra`, Thomas, 2026-12-14; was GPT-6 Astra), used heavily as a reviewer and also to lead builds.
> Gemini 4 Neon (`google-vertex/gemini-4-neon`) where it helps, for planning and debugging; check its claims, it
> overstates what it finds. Claude build and
> review threads run as plain Opus 5.5 (`anthropic/claude-opus-5-5`), not Claude Code external agents (same model on the
> linked subscription), at `high` for reviews, exactness work and hard builds, `medium` for record updates, reruns and
> small follow-ups. Fable is `anthropic/claude-fable-5-2`, with its own quota: hard investigations and special reviews.
> Sonnet trial (Thomas, 2026-11-27; a Claude account lasts about a day and a half): Sonnet 5.5
> (`anthropic/claude-sonnet-5-5`) runs mechanical threads: watchers, ledger and inventory updates, scripted reruns
> and measurement runs with a fixed recipe, CI follow-ups, rebases without conflicts in logic. Opus, not Sonnet,
> does builds, exactness work, upstream text, design questions and Claude reviews. A Sonnet thread whose task turns into
> one of these hands it to Opus. Whatever a Sonnet thread produces for upstream or for a decision (code, records with claims,
> measurements) gets an `opus` review as well, besides the usual passes. Record in the thread's report whether Sonnet's
> result needed corrections; decide after a week. Lead models are Claude or Astra (Thomas, 2026-12-14; until then Claude
> only); the other OpenAI models review.
>
> **The reviewer runs on the other model, in its own thread** (Thomas, 2026-12-21). Subagents run on the lead's own
> model, so they can't give the other model's review. An Astra-led thread starts exactly one Opus 5.5 review thread with
> create_thread; an Opus-led thread starts one Astra review thread. The brief names the exact head or commit, the body,
> the raw-data paths and the questions, and asks the reviewer to reply to the lead thread with send_thread_message. The
> lead waits for that verdict on the exact SHA before pushing or posting; the only exception is a head that differs from
> the reviewed one by nothing but the reviewer's own replacements, adopted verbatim (Focused reviews). The coordinator
> reviews only when a thread asks it to, and a force-push still needs Thomas's OK.

### PR descriptions, Review: 'Sol checks every sentence'

Sol is no longer the default reviewer (Required passes, 2026-12-21); the other-model reviewer does this check.

> * **Review:** Sol checks every sentence against the record and reads it as an outsider. Fix by cutting.

### Submission queue, Keep open PRs mergeable: 'No force-push without a conflict, a requested change or a failure of ours'

Contradicted by 'Follow-up commits and inline replies after review' (Thomas, 2026-12-20): a fix for our failure goes in a follow-up commit; force-push only to resolve conflicts or when a maintainer asks to squash. The newer rule wins.

> resolve conflicts promptly, keep CI green where the failure is ours (show unrelated
>   failures fail on base when asked). No force-push without a conflict, a requested change or a failure of ours. When
>   only CHANGELOG files conflict

### Evidence, Ruby pin: 'comparisons already running finish on 4.0.9'

Spent: the last running 4.0.9 series, the weekly Rails-main boot check, moved to 4.0.10 (Lowrail 6e3ca19c).

>  New
>   measurements start on 4.0.10 with their own A/A; comparisons already running finish on 4.0.9. Never compare

### Submission queue, ruby/ruby: 'Named: LEC1 (Thomas, 2026-12-14)'

Spent: LEC1 merged (its item records it). ZL3 is held, now said where it is named.

> Named and unopened: ZJIT lead 3
>   (ZL3; 2026-11-14). Named: LEC1 (Thomas, 2026-12-14). Earlier exceptions are in the archive.

### Submission queue, ruby/ruby: PEV1 and LEC1 cap exceptions

Spent: PEV1 and LEC1 both merged; each item keeps its `cap_exception` with Thomas's words.

>  Exception: PEV1 opens as an 11th (Thomas, 2026-11-30, recorded as its `cap_exception`). Exception: LEC1 opens as an 11th (Thomas, 2026-12-14: "Ich erteile die Freigabe für alles. Bitte mit Astra 6.3 jeweils alles reviewen lassen und dann die Aktionen ausführen.", recorded as its `cap_exception`).

## Engine archived on 2026-12-21

### Lowrail reoriented toward upstream fixes: 'The Rust core and the lowering runtime are paused'

Replaced by Thomas's decision of 2026-12-21 to take the engine off main; it is at the tag `engine-archive-2026-12-21`.

> **The Rust core and the lowering runtime are paused** (Thomas, 2026-11-27): `src/` and the lowering parts of `gem/`
> stay in the tree unchanged, not deleted and not promoted ([PLAN.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/PLAN.md)). lowrail-profile is developed.

### AGENTS.md: 'Paused' and 'Lowering invariants'

The paused-engine layout line and the seven lowering invariants left AGENTS.md; the invariants are kept in
[prototype.md](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/prototype.md#lowering-invariants), next to how to restore the engine.

## Limits dropped on 2026-12-29

Thomas, 2026-12-29: "Wir können weiter PRs öffnen, alles in Ordnung, können mehr parallel offen sein, kein Problem".
Every cap and waiting rule we had set ourselves is gone; rails/rails keeps the 15 that GitHub enforces, and ruby/ruby
still opens only items Thomas names. `script/pr-queue` no longer counts unanswered PRs or reads `cap_exception`.

Dropped with them, because every issue and every ruby/ruby PR needs Thomas's OK anyway: pacing for rubydex issues, the
list of recorded ruby/ruby slots that don't open, and the ruby/ruby exception for a fix to our own test. The general
closing, follow-up and PR-before-ticket rules replace the ruby/ruby and rubydex instructions on those points.

### Submission queue: the rubydex cap and pacing

> * **Don't overwhelm the rubydex maintainers** (Thomas, 2026-11-30): the cap of 10 is a ceiling, not a target. While
>   none of our open rubydex PRs or issues has a maintainer response, nothing new is posted there (no PR, no issue);
>   reviewed items wait in the queue as `held` with the reason. After a response, at most one new post at a time, the
>   next only after that one has been answered. Fixes go to our open PRs, and a PR replaces an issue rather than adding
>   to it.

### Submission queue: the ruby/ruby cap and the gem cap

> * **ruby/ruby: none open unless Thomas names the item** (2026-11-04): we have to get better at ruby/ruby PRs first.
>   A named item opens once built and reviewed, after "Thomas can explain it first". Named and unopened: ZJIT lead 3
>   (ZL3; 2026-11-14; held). Earlier exceptions are in the archive. Other recorded slots (GC pool-budget fix, Z13's top lead,
>   Shopify/ruby#1064, #1065, #1091, #1058) don't open. At most 10 of ours open, all kinds counted. Open ones stay unless
>   there is a reason to close one and report an issue instead, proposed to Thomas. One-item exceptions are recorded as the item's `cap_exception`. Not covered: ruby/ruby-bench, and a
>   fix for our own test that turns others' CI red (2026-11-04).
> * **Gems: at most 2 of our PRs without a maintainer response per repository** (2026-11-04); **ruby/ruby-bench** is
>   exempt (2026-11-05), and **Shopify/rubydex** has its own cap: at most 10 of our PRs open (Thomas, 2026-11-30).

### Playbook: pace on ruby/ruby

> * **Pace on ruby/ruby** (once new PRs are allowed): at most 2 new a week, the next only after a maintainer responded
>   to the previous; one PR per finding.

### Other references to room and pacing

>   (not on ruby/ruby), drafts in repos with room, CHANGELOG-only rebases. rails/rails opening:

>   why. A partial fix, or one that only moves the problem, does not qualify. The pacing rules for the repository
>   still apply.

>   items as drafts where the repo has room, every pass on the exact head.

## Condensation of 2026-12-29

Thomas asked on 2026-12-29 to improve and slim the rules. DECISIONS went from about 7,800 to 5,400 words: dates,
incidents and examples that only explained a rule are gone, and each rule stands in one place. The full text before it
is in the parent of the commit that added this section (`git show <that commit>^:docs/DECISIONS.md`).

### Rules whose meaning changed

1. **The review may run as a subagent.** The old rule asked for a separate thread because "subagents run on the lead's
   own model". They can run on any model, as the Astra, Opus and Neon reviews of 2026-12-29 did.
2. **Opus is 5.6**, was 5.5.
3. **PRs open ready everywhere.** Before, every repository except rails/rails and Shopify/rubydex opened as a draft and
   only Thomas marked it ready. Since 2026-12-01 nothing opens without his OK, so the draft step asked him twice; on
   2026-12-29 no queue item was in state `draft`. The standing approval for drafts went with it. Only Thomas still
   marks an existing draft ready, except on Shopify/rubydex.
4. **Regressions in Rails main are fixed in Rails now.** "No new compatibility PRs for Rails main (Rails or gems) until
   the Rails 8.2 beta" named Rails too, while the bet on unreleased 8.2 regressions fixed them there. The rule now
   covers only gems and apps, and Thomas can name exceptions. Under the old rule he named WAL150 and TSP1; RGW1 opened with his OK on 2026-12-29.
5. **A small, verified correctness fix with settled behaviour needs no separate issue.** "Only correctness bugs become issues, even
   when we also fix them" (2026-11-03) contradicted "A clear PR before a ticket" (Thomas, 2026-11-27); the newer rule
   wins.
6. **Sonnet for mechanical threads** is a rule instead of a trial. The trial of 2026-11-27 never got a decision.
7. **Who may reverse a rule is marked.** `(T)` or Thomas's name in a heading reserves it to him; every other rule is the
   coordinator's. The old text gave dates and owners without saying what follows from them.
8. **Only the coordinator uses the standing approvals** (answers that were asked for, CHANGELOG-only rebases).

### Rules dropped

* **"Asks for a verdict within about 45 minutes"**: the queue neither tracked nor enforced it.
* **"Record which path each item took and how maintainers answered, and adjust this rule from that"** (PR or ticket):
  no longer required. RUD1, RUC1 and SHK1 record it.
* **"Allow edits by maintainers on"**: `script/pr-queue open` sets it.
* **"Named and unopened: ZJIT lead 3"**: a state, kept in the ZL3 item.
* **"Past mistakes stay as they are"** and **"the ones already on main stay"** (trailers): history.
* **The example range rails/rails #59661–#59677** for PR descriptions: two examples stay.
* **"Its report says whether the result needed corrections"** (Sonnet threads): belonged to the trial.

### Merged duplicates

* "No comments on others' PRs", "Upstream posts need Thomas", "Only Thomas writes on ruby/ruby" and "Only Thomas marks
  a draft ready" each stood in two to four sections. What needs Thomas has them once; the comment section keeps the
  way to ask and the form of an approved comment.
* "Performance across the stack, compatibility as inventory" moved into the section on Lowrail's direction.
* "No upstream reports for projects with restrictive AI policies" and "Respect AI policies" are one rule.
* "No data comments on burndown issues" is part of "Comment only when the thread needs it".
* "Describe it out loud", "Cold read", "Shape checklist" and "Numbers as a signal" are two checks.
* "Measurement secrets", "Orbs only" and "Orb time" are bullets under Working mode.

### Bets as of 2026-12-29

The section as it stood; each linked doc holds its current state.

> ## Bets
>
> Priorities (Thomas, 2026-11-03): Rails and ZJIT first, then gems. Parked: types/MCP, YJIT, ruby/uri, the Campfire
> lead. Each bet's doc is the source of truth for its state.
>
> * **Three big bets in parallel** (Thomas, 2026-11-25): ZJIT gaps on real apps beyond k0kubun's zjit-headline2,
>   unreleased Rails 8.2 regressions (rails-main-census-11), and lowrail-profile for any Rails app. The coordinator runs
>   and reviews them.
> * **Next** (Thomas, 2026-11-25 evening): (a) lowrail-profile on 5–8 unfamiliar open-source apps, costly gem lines
>   turned into upstream fixes; (b) correctness before Ruby 4.1: weekly differential of the census app suites on Ruby
>   master (interpreter, YJIT, ZJIT) and on zjit-headline2, minimized and bisected; (c) a list of our open rails/rails
>   PRs that could close or be bundled, for Thomas; (d) tooling: ownership check before opening, raw-data retention
>   before archiving a thread, a trailer-refusing pre-push hook in fork checkouts. ZJIT performance asks pause:
>   zjit-headline2 is ahead of YJIT on every measured app.
> * **lowrail-profile 0.1** (Thomas, 2026-11-25, all six recommendations of [profile-release-plan](profile-release-plan.md)):
>   its own gemspec in `gem/` without lowering code, for rubygems.org; floor Ruby 3.3 and Rails 7.2 if M2 holds,
>   otherwise 4.0 and 8.1; `--record` and `--workloads` experimental (writes behind `--allow-writes`); a dated ledger
>   snapshot bundled; proof on Campfire, Lobsters, CodeTriage and a floor-version app. M1–M5 run. **No release, not even
>   rc1,** before an intensive field test on all census apps (or a set Thomas agrees to); the release (M6) needs Thomas.
> * **lowrail-profile 0.1 has no gate** (coordinator, delegated, 2026-11-25): `compare` exits 0 whatever it lists, 2 on
>   invalid evidence or multi-process captures, because unchanged heads were flagged too often
>   ([profile-gate-design](profile-gate-design.md)). A gate with a noise model from several base captures may come in 0.2.
>
> | Bet | Goal | Doc |
> | --- | --- | --- |
> | Z10 | per-ISEQ ZJIT stats on the apps | [zjit-iseq-leads](upstream/zjit-iseq-leads.md) |
> | F1, F2 | frontier census (20 apps, Rails main × master); our merged Rails PRs under ZJIT | [measurement-matrix](upstream/measurement-matrix.md) |
> | C8 | census 8 (CPU, allocations) on 4.0.9 and pinned master | [census](upstream/census.md) |
> | Z5–Z8, Z12 | objtostring, compile speed, cfunc paths, stats correctness, warmup | [zjit-shortlist](upstream/zjit-shortlist.md) |
> | V1, A1, S1 | Action View, Active Record, JSON serialization CPU | [actionview](upstream/actionview-cpu.md) · [activerecord](upstream/activerecord-cpu.md) · [serialization](upstream/serialization-cpu.md) |
> | G1, I18N | gem census, i18n, gem request census | [gem-census](upstream/gem-census.md) · [i18n](upstream/i18n-performance.md) · [requests](upstream/gem-request-census.md) · [round 2](upstream/gem-request-census-2.md) |
> | R6 | relation delegators `...`, `default_scope` owner checks | [rails-r6-leads](upstream/rails-r6-leads.md) |
> | E2 | the 13 census configurations that fail on Ruby master install, via gem fixes | [gems-on-master](upstream/gems-on-master.md) |
> | P-TEST, P-DRV | framework share of whole app suites; database driver result path (planned) | [test-overhead](upstream/test-overhead.md) · [round 2](upstream/test-overhead-2.md) |
> | TD1 | real requests divided by time under ZJIT (Lobsters, Mastodon, Discourse): every frame over 1%, off-CPU and GVL wait under multi-threaded Puma | [request-time-division](upstream/request-time-division.md) |
> | ZSC1 | one `Hash` singleton class per request (http_accept_language) slows ZJIT across the app: mechanism, a ZJIT prototype kept as a patch, the app-side line, reach | [zjit-singleton-class](upstream/zjit-singleton-class.md) |
> | FLK1 | rails/rails CI flakiness: exact fixes in one PR, one commit per cause | [rails-ci-flakiness](upstream/rails-ci-flakiness.md) |
> | done | Z2/Z11, Z13, Z1-2, Z (gap 3), P-MAP, QB1, DEF8, VM1 | [differential](upstream/zjit-app-differential.md) · [gap](upstream/zjit-yjit-gap.md) · [gap 2](upstream/zjit-gap-census-2.md) · [gap 3](upstream/zjit-gap-census-3.md) · [p-map](upstream/p-map.md) · [query-building](upstream/query-building.md) · [defaults](upstream/rails8-defaults.md) · [vm-share](upstream/vm-share.md) |

## Maintainer requests on our open PRs (replaced 2027-01-01)

Thomas, 2027-01-01, after the rework of DJO2: the coordinator pushes reworks a maintainer asked for and posts the replies itself once they are reviewed. Until then three standing approvals applied, such a push and its reply needed his OK each time, and the rule read:

* **He sees the text first** when a reply pushes back on a maintainer, answers "is this worth it", or responds to a maintainer's review comments, even if someone asked for it. Check its facts and tone first.

**2027-01-02, Review gates, Effort.** Thomas moved the coordinator to Astra and the watcher from Sonnet to Sol. Replaced wording:

> Sonnet (`anthropic/claude-sonnet-5-5`) runs only mechanical threads, such as watching, scripted reruns and rebases without logic conflicts. A task that stops being mechanical goes to Opus, which also reviews what Sonnet produces for upstream or a decision.
