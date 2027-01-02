# Decision register

The rules in force, each stated once. **(T)**, or Thomas's name in a heading, marks his decision and covers what stands below it; only he reverses it. The rest are the coordinator's. When a rule changes, replace its text here and move the old wording, with date and reason, to [decisions-archive.md](decisions-archive.md). State, results and incidents belong in the linked docs. Decisions about the archived engine are linked from [prototype.md](prototype.md#its-documents).

## What needs Thomas

These hold above everything below.

* **Every upstream action needs one approving model review on the exact head or text, then Thomas's OK (T).** This covers opening a PR, pushing to an open one, editing a body, and every comment or reply. The coordinator sends him links, text and a recommendation. After his OK it acts, records a `thomas` pass on that head and reports back. When he asks for a specific action himself, that request is his OK.
* **Four standing approvals (T), for the coordinator only:** opening the next rails/rails bug fix from the queue when a slot is free, if Astra and Opus both approved it and the coordinator ran its tests with and without the fix on the Rails main of that moment (`ci: base`, which `open` checks; record the `thomas` pass with this rule, send him the link; performance PRs, new or changed public API and fixes the reviewers disagree on still need his OK); posting an answer, re-test or data point that someone asked us for, if it is reviewed, measured and useful, except on ruby/ruby; `script/pr-queue rebase ID --push` when only CHANGELOG files conflict; and carrying out what a maintainer asked for on one of our open PRs, except on ruby/ruby: push the rework (with a lease if it has to be rebased), update title and body to match, and reply, once Astra and Opus both approve code and texts on that head and the coordinator ran the tests (record the `thomas` pass with this rule, send him the link).
* **Unsolicited comments on other people's PRs and issues** need his OK for that exact text ([how](#no-comments-on-others-prs-without-thomass-approval-thomas-2026-11-04)).
* **Ruby and ZJIT work is paused (T, 2027-01-01)** until the ZJIT team has merged our open PRs; Thomas says when it resumes. Start no new fixes, measurements, reviews or drafts for ruby/ruby or Shopify/ruby, and write down a lead found in passing. The watcher keeps following our open PRs there; bring Thomas maintainer requests and failures on them. Measuring Rails work under YJIT and ZJIT goes on.
* **Only Thomas writes on ruby/ruby (T).** Give him facts and links, not reply text. PRs open there only for items he names, and he approves body updates after an explanation he can retell.
* **He sees the text first** when a reply pushes back on a maintainer, declines part of a request, or answers "is this worth it", even if someone asked for it. Check its facts and tone first.
* **Only Thomas marks an existing draft ready (T)**, except on Shopify/rubydex.
* **Ask him** before a new issue, a release (lowrail-profile included), any force-push no standing approval covers, a visibility change, anything destructive or irreversible, and before reversing one of his decisions.
* **Decide, then document (T):** within these rules, act on the recommendation you think is right and record it here with its reason.

## Lowrail reoriented toward upstream fixes and advisory types (2026-11-02)

**Lowrail is a discovery tool.** It measures real open-source Rails apps on Rails main, finds avoidable work and wrong results, and upstreams small, exact fixes where the problem lives: Rails, Ruby and ZJIT, central gems. The runtime lowering failed its YJIT gate and Feature #22459 was declined, while the measurements found fixes that maintainers merged ([ledger](upstream/contributions.md)).

* **The lowering engine is archived (T)** at the tag `engine-archive-2026-12-21`, together with `bench/request_pairs.rb`. Restoring it needs Thomas ([how](prototype.md#restoring-the-engine)). Advisory types and MCP are parked ([types-usefulness](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/types-usefulness.md)). lowrail-profile is developed. Not restarted either: interpreter-instruction pricing, the sealed tier, guarded endpoints, Rails 8.2 re-certification, promotion of #22459.
* **YJIT is the production reference (T).** Interpreter numbers alone don't carry a claim.
* **Prefer patterns every app runs** (`where`, SELECT compilation, `tag.*`, params) over hotspots of one app. App numbers show breadth; they are not the headline.
* **Performance PRs need large relevance (T):** the effect reaches many apps or a widely used gem, or moves a whole request, test run or ruby-bench benchmark measurably. Fixes for niche gems and small wins in niche gems or rare paths are recorded as `held` and not opened later as they are. Every item states its reach in `impact` before review.
* **Rails, central gems and Ruby (T).** [Inventory](upstream/contributions.md) what Rails main breaks in single apps or niche gems, with callers and a proposed fix; no PR unless Thomas names an exception.
* **Wrong behaviour in Rails is fixed when ordinary code can hit it (T, 2026-12-30),** even if no public app is known to; private apps count. The item names the code that triggers it and says whether the last release or a neighbouring method already behaves that way.
* **Regressions in Rails main are fixed in Rails (T).** Until the Rails 8.2 beta, the same inventory rule applies to central gems.
* **Current versions only (T):** no PR for a break that needs a long-superseded dependency version.

## Bets

Rails and ZJIT come first, then gems (T). Each bet's doc is the source of truth for its goal and state. Parked: types and MCP, YJIT performance, ruby/uri, the Campfire lead.

**lowrail-profile 0.1 (T):** its own gemspec in `gem/` without lowering code. No release, not even rc1, before an intensive field test on all census apps or a set Thomas agrees to ([plan](profile-release-plan.md)).

**`compare` has no gate:** it exits 0 whatever it lists, and 2 on invalid evidence or multi-process captures, because it flagged unchanged heads too often ([why](profile-gate-design.md)).

## Working mode

* **Reports from other threads are claims.** Check a fact that a decision rests on before you relay it.
* **Judge today's situation on its merits (T).** Old maintainer decisions are context. Argue from current behaviour and evidence.
* **Child threads report only to the coordinating thread**, with send_thread_message, never with notify_user, and are snoozed indefinitely. The coordinator tells Thomas.
* **Measure without credentials** and name methods without inspecting objects. `script/commit` and the pre-push hook scan new content, nested archives too; only the exact all-zero token in `tests/fixtures/zero-token` is exempt.
* **Commit with `script/commit -F MSGFILE`**, in Lowrail and in upstream checkouts: Thomas Klemm `<github@tklemm.eu>` as author and committer, no trailers. A plain `git commit` in Amp adds one. Run `script/install-fork-hooks DIR` on every fork clone before its first push, and check that `git log --format='%(trailers:only)' base..HEAD` is empty before every fork or upstream push. Rebase with `script/git-signed pull --rebase origin main` so signatures survive. Upstream: one commit per fix on a freshly fetched base.
* **Lowrail commits and fork previews leave no trace upstream.** Lowrail commit messages contain no `owner/repo#N` and no issue or PR URL. PRs in our forks (title, body, commits, comments) also avoid `#N` and `@`-mentions. GitHub shows each on the upstream thread for good. Name upstream work by queue ID or in backticks, such as `rails/rails 60073`.

### Orb time (Thomas, 2026-11-04)

* **All work runs in orbs (T)**, as many as it needs. Thomas's Mac is not used; arm64-only checks are skipped unless he offers it for one run.
* **Pass `orb_size` on every create_thread:** a1.medium for watching, reviews, records and light suites; a1.large for Ruby builds, app and framework suites, differentials and benchmarks. Use a larger one only for a short burst, say why in the prompt, and archive the thread afterwards. a1.medium is the minimum. Check `amp orb system-metrics` of a similar task before sizing.
* **One central watcher** checks every open upstream PR at 07:00 and 15:00 UTC. Other threads keep no PR watch schedules.
* **Let orbs pause:** no sleep loops or long polling, stop services when done, batch messages, archive finished threads.

## Upstream etiquette

* **Comment only when the thread needs it:** to answer a question asked there, to report a bug or verified fix that bears on it, or with a change it waits for. Benchmarks of others' PRs, related breadth, overlap with ours and data for others' burndown issues (T) stay in our docs. Our PR is the claim on an issue.
* **No pings (T)** on open PRs or issues, and no request to merge, rerun or review faster.
* **Collaborative, not credit-seeking:** don't point out overlap, ask who lands what, or offer to close ours for theirs. Close ours only at a maintainer's request, when it is superseded, or when Thomas can't stand behind it (T), with one neutral line.
* **No issue or discussion** on things Thomas doesn't understand well or where we have little to add. An issue needs a verified bug or a question we can answer.
* **Building on someone's PR (T):** keep their commits and authorship and put ours on top, only when all of this holds: it makes the maintainers' merge simpler, both changes serve one concern, they depend on each other or conflict, and the author agreed or has been inactive for weeks. The body names their PR and what ours adds in one sentence. Never take over an active author's PR; rebase onto it or wait.
* **Thank for something concrete**, in one plain sentence, never as filler. No separate thank-you after a plain merge unless they put real work into it; otherwise a 👍 on their comment or review, or nothing.
* **Leave out "I" and "we"** where the sentence works without; where a person is needed, write "I".
* **Closing comments** accept the point and add one neutral fact for the record. They don't belittle our result or reopen the decision.
* **Respect AI policies (T).** Before building for a repository, read its CONTRIBUTING, PR template and any AI_POLICY file. Where AI-generated contributions are banned, open and report nothing; the project stays measurement corpus. Where disclosure is asked for, the body discloses.
* **Search before building:** open, closed and Dependabot PRs, issues, earlier maintainer decisions, and recent maintainer commits and PRs on the same functions.
* **ZJIT ideas are free to take** unless the issue has an assignee, an open PR exists, or a tracker table names someone.
* **Rails doesn't take JIT workarounds.** A Rails performance PR needs a win of its own in the interpreter or in allocations. When the win comes mainly from how a JIT compiles a construct, it becomes a ZJIT PR that cites the closed Rails PR and the maintainer's comment and keeps the commits and credit of work it builds on. Post nothing on the Rails PR.
* **YJIT is in maintenance mode:** it gets correctness fixes only. Performance and allocation-parity work targets ZJIT; YJIT findings go to [yjit-leads](upstream/yjit-leads.md) and are not built. Our open YJIT PRs stay open and maintained.

### No comments on others' PRs without Thomas's approval (Thomas, 2026-11-04)

Orbs draft at most and ask the coordinator, who asks Thomas unless a standing approval applies. An approved comment opens with "Heads-up in case it's useful:", states the effect in one sentence, gives the minimal repro, names an existing fix or PR, and stops. It has no thanks, judgement, proposals or numbers nobody asked for.

### Nothing internal upstream (Thomas, 2026-11-14)

Upstream text contains only what helps people there decide (T). It never mentions Lowrail, our queue, held branches, our own reviews and reviewers, internal IDs, census numbers, orbs or process. Describe a setup in neutral words ("35 Rails workloads"). Drop every column, row, link and sentence the reader wouldn't miss.

## Pull requests

* **Thomas can explain it first (T).** Before a ruby/ruby PR or any issue opens, he can say in two or three sentences what is wrong, what changes and why it is safe. Give him a short explanation with a minimal example. Building, measuring and reviewing come after that.
* **A clear PR before a ticket (T).** A PR whose body has the repro, actual and expected output and the versions tested replaces an issue when the expected behaviour is settled by docs, tests or an earlier ticket, and the fix is small and verified. Draft a ticket for Thomas when the right behaviour is the maintainers' question, a language or API behaviour changes (ruby/ruby wants those on Redmine), the fix is large or reaches into the design, or there is none. A crash is decided the same way. A possible security problem follows the project's security policy, never a public post.
* **One concern per PR.** On ruby/ruby one PR per finding, touching the VM, YJIT or ZJIT, never two.
* **Fix the shared helper and write code like a person would (T).** Improve the helper so that every caller gains, instead of special-casing one public method or copying the helper's checks. No duplicated logic and no fast path for one caller. Measure each caller that changes.
* **Do less work, don't inline helpers (T).** A Rails performance PR reduces the work itself, such as walks or allocations, and is judged on ZJIT first, then YJIT. Method-call overhead alone is the JIT's job and goes to ZJIT.
* **Code shape maintainers prefer:** guard a nil once before a loop instead of `&.` in it; name a compound guard as a private predicate; hoist a condition out of a literal or argument list into a local; between frameworks, a documented load hook in the one that depends on the other, instead of `rescue LoadError` or `defined?`; `to_s` on Symbols in Rails. In gems, follow earlier merges.
* **Guards in the target repository's idiom (T).** A guard stays for a real caller, a documented case, or a correctness or safety property, never for "exactly like before for any object". The body names an accepted difference outside the contract in one sentence. A review lists each surviving guard with its reason.
* **Tests check behaviour, one thing each (T):** no allocation, instruction or call counts and no internal state. Assert the invariants the change relies on. Add one only where a plausible regression would break behaviour.
* **Few, clean commits;** the reasoning goes in their messages.
* **After a maintainer review, push fast-forward follow-up commits (T)** and reply on each inline comment in one or two lines with the commit SHA. Add a top-level comment only if the review summary asks its own question. Force-push only to resolve conflicts or when a maintainer asks for a squash. Answer a review with the change or one named blocker, not a menu.
* **Cite only relevant, current projects, the most used first (T).** Check stars, downloads and the last push or release before naming one. Drop archived, abandoned and niche projects and superseded versions. Restore and compatibility PRs name their callers.
* **Cross-link interlocking changes in the body**, one sentence, updated as the other side moves, never as a comment. Every cross-repo reference carries owner/repo; link branches.
* **Unreleased upstream evidence** may be cited when the body says it is unreleased.

### Playbook from the PR retrospective (2026-11-04)

Evidence per rule: [pr-retrospective](upstream/pr-retrospective.md).

* **ruby/ruby gets no LLM attribution** and only work Thomas can explain in every detail (T).
* **Ask on the tracker before a ZJIT design change (T)** (profiling, speculation, invalidation, recompile policy, new per-ISEQ state, new HIR instructions, or more than about 150 lines): a Shopify/ruby issue with the data and one concrete ask, then the PR once the team says go.
* **A ZJIT performance PR needs a `run_benchmarks.rb` effect outside A/A**, unless the team asked for it or it removes a permanent exit. Show one base, A/A and head comparison as raw tool output, a stats diff with only the lines that move beyond the A/A, the mechanism (HIR or the changed path) on the real call shape and the smallest common input, and `zjit_alloc_bytes` for new per-ISEQ or per-profile state, in under about 120 words of prose.
* **Gems:** check maintainer activity and the repository's idioms before building.
* **No follow-up to a fix a maintainer called narrow, and nothing in code a maintainer is reworking.** Exception (T): a complete fix of the problem an open PR addresses may open as an alternative when it covers that PR's cases and more, or is simpler, and has no regression the other lacks. A partial fix doesn't qualify. Its body links that PR first and says in one or two sentences what differs and why.

### PR descriptions (Thomas, 2026-11-03 to 11-05)

A maintainer gets the point in seconds without our notes. If it reads like a report, it is too long.

* **Shape:** the title says what changes. Two or three short paragraphs, usually 50 to 120 words in total: what breaks or is wasted, where and why, with one concrete example; what the change does, why it is safe for released versions and existing callers, and the one boundary a reviewer would ask about if users can hit it; for restore and compatibility PRs, who is affected. More than about 150 words means the change should be split or simplified.
* **Numbers:** a performance PR gets one small before/after table whose heading says what was measured. Cells stay short; explanations go in the prose. Instructions are never called time. A correctness PR has no numbers, unless it also closes a performance regression. Then the body names the older release and shows the gain in the project's format when its A/A is clean, otherwise in one Callgrind line with its A/A; wall time only with its full spread and A/A.
* **Leave out**, unless a rule here asks for it: run and suite counts, commands, SHAs, pins, versions tried, A/A, methodology, ruby-bench placement, differential sizes, review history, rejected variants, private or `:nodoc:` override boundaries, footers, an AI disclaimer unless it matters or the project asks for it, and "this is not a speed claim". Answer such questions in a reply.
* **Language:** full sentences and plain words. No internal labels, arrows, shorthand, stacked qualifiers, headings, checklists or bold.
* **Fixed parts:** a stacked PR starts "Stacked on #N, which should merge first; only the last commit (`sha`) is new here." Redmine tickets are links ([Bug #N](https://bugs.ruby-lang.org/issues/N)). How we found it is one clause. Cite an earlier PR of ours by reference and what it tried.
* **Review:** the reviewer checks every sentence against the record and reads it as an outsider. Fix by cutting.
* **Examples:** ankane/blind_index#62, activerecord-hackery/ransack#1795.

### No unnecessary code comments in upstream PRs (Thomas, 2026-11-10)

**Default to zero new code comments (T)** in upstream code, tests and benchmarks.

* A comment stays only when a reader would otherwise undo or misread the code and that file's maintainer would keep one: one short line, why not what, in the file's style and comment density. A reviewer's "comment so nobody deletes this" is no exception; prefer a behaviour test or the commit message.
* Never restate the code, narrate the change, or mention the PR, a measurement or what was removed.
* No comment above a public or documented method unless it is API documentation. Internal helpers get `# :nodoc:` on the `def` line unless the enclosing class or module already has it.
* Structure the edit so that unchanged lines and existing comments don't appear as `+` lines.
* Every review reads each `+` comment line in `git diff base..HEAD`. A superfluous comment or avoidable re-indentation is a must-fix.

### Line permalinks for callers (Thomas, 2026-11-04)

Link every cited caller to the exact line at a commit SHA: for a gem, the commit of its latest release (without a tag, the version-bump commit or the rubygems.org source), with the version in the link text; for an app without releases, the default branch's current SHA, with the branch named. Check the gem's default branch too: if it already fixed the call, say "fixed on main, unreleased". Quote the line exactly or mark it shortened. Before posting, open each link and confirm the line.

## When Rails restores a private API, and other open calls (decided 2026-11-04 at Thomas's request)

* **No deprecation shims for internal API:** private or `:nodoc:` breakage is fixed in the gem or app that relies on it; Rails gets a fix only when Rails itself is wrong. This wins over the next rule (T).
* **Public API removed without deprecation is restored**, deprecated if the new name is better. Private API only when the removal is unreleased, several real callers break (or one large one breaks silently or wrongly), and the restore is small and keeps the change's purpose. The PR says the API is private and names the callers. Otherwise record it, or make a small fix in the gem or app where its maintainers are active and the scope rules allow it.
* **rspec-rails release:** no issue for now; ask once a Rails 8.2 beta is out.

## Submission queue (2026-11-03)

Every candidate gets one file in [items](../bench/upstream/pr-queue/items) once its branch and body exist: title, exact body, impact, rank by effect and breadth, and every pass with its head ([format and commands](../bench/upstream/pr-queue/README.md)). It opens only through `script/pr-queue open ID`, strongest first. A refusal is fixed, never worked around. A candidate made moot upstream becomes `superseded` or `closed` with a note.

* **PRs open ready for review (T)**, not as drafts.
* **Several PRs may be open in parallel (T):** no cap, and no waiting for a maintainer's response before opening another independent PR. Only rails/rails has a limit, 15 including drafts, because GitHub enforces it. A Rails PR covers one topic and is as large as a complete, correct fix needs (T, 2027-01-01): don't hold or narrow a fix for its size alone. When all slots are taken, new PRs wait in the queue; never close a PR we still stand behind to free a slot.
* **ruby/ruby PRs open only for items Thomas names (T).** ruby/ruby-bench isn't covered.
* **Read the repository's rules and run its CI commands before opening (T).** Record in `contributing:` what CONTRIBUTING and the PR template ask for (tests, CHANGELOG, commit format, CLA), and follow it. Take the test and lint commands from the repository's CI workflow, run them on the exact head, locally or in our fork, and record the commands or the green run's URL in `ci:`, with the jobs we couldn't run. The test file we changed is not enough: ruby#21295 passed its own test and turned 31 checks red.
* **Check ownership** with `script/ownership ID` within three days before opening, and read the hits. Record `introduced_by` and `tracker` where they exist.
* **Stacked PRs open right away**, and the lower one links back. Once the lower one merges, rebase the upper one to its own change.
* **Keep open PRs mergeable:** resolve conflicts promptly and fix CI failures that are ours. When asked, show that an unrelated failure also fails on base. Our forks hold no Actions secrets, because maintainers can edit our branches.

## Evidence and measurement

* **Does it matter, before building (T).** Before any code, state the saving per call (µs or instructions) and its estimated share of a realistic census-app request with database, views and rendering, from an existing profile or a time-division estimate. A small share parks the item until something changes; the coordinator decides. A whole-request number in a body says what the measured action does.
* **A regression is a claim until its cause is read (T).** Before calling a finding an upstream regression, read the PR that caused it with its description, inline review comments and linked issues, and look for a sentence or test that intends the change. Without a PR, read the commit. Quote what you found in the item, or say what you read without finding a stated intent. A reviewer checks the finding itself before a fix is built.
* **The newest stable Ruby release (T)**, now 4.1.0, as the source build with YJIT and ZJIT from `script/install-ruby`, for census, evidence and new bets. New comparisons move to a patch release when it comes out; pinned Ruby master with its SHA where that fits better. On master, measure boot and the interpreter, YJIT and ZJIT allocations with A/A on the stats build. Comparisons already running on 4.0.10 and the apps that don't install on 4.1.0 stay on 4.0.10; the weekly boot check runs each app on 4.1.0 unless it is one of those apps (T, 2027-01-01) ([list](upstream/census.md#ruby-pin-410-and-the-apps-that-stay-on-4010)). Every A/A and before/after pair runs on one Ruby. Never compare across pins. Open bodies with older numbers stay; they name their Ruby.
* **Where claims come from:** Callgrind instruction counts with a fixed heap and an A/A are primary ([bench.md](bench.md)). Body numbers come from `script/upstream-bench` ([body-numbers](upstream/body-numbers.md)). App pages find sites but can't price them. ZJIT speed claims come from ruby-bench with an A/A.
* **Always test ZJIT (T).** Every candidate reports its micro on master with ZJIT (`--wall`, with A/A), or says that its path doesn't run on 4.1. Census rounds, field tests and reviews include a ZJIT pass too. The body mentions ZJIT only when it adds something. A Rails change made only for ZJIT needs a win of its own on the Ruby pin. A JIT wall-time loss blocks the change only when `script/upstream-bench --wall` with at least 30 rounds claims it: A/A interval containing 0, change interval excluding 0. It blocks until explained or accepted.
* **Performance PRs for Rails and gems are also measured on the newest Ruby 4.0 release (T, 2027-01-01)**, now 4.0.10: the same `script/upstream-bench` micro in the interpreter and under YJIT, with its own A/A. Many apps move to 4.1 only later. The body leads with the newest release and names 4.0 when the gain differs clearly. A loss on 4.0 blocks the PR until it is explained or accepted.
* **Census rounds add a ZJIT stats pass on master** with `--zjit-exec-mem-size=512 --zjit-mem-size=1024`. No counter is reported unless `compile_error_out_of_memory` is 0 in every run.
* **Allocations are claimed as objects per call.** `--wall` runs with GC off. A GC time stays in the record; wall time with GC needs its own GC-on cohort with a passing A/A and a change interval excluding 0 ([why](../bench/upstream/gc_jit_windows/README.md)). Timed windows read no files and create no finalizable objects.
* **Write down every ZJIT lead** in the [lead queue](upstream/zjit-iseq-leads.md#queue-which-leads-are-free-2026-11-03) with fallback or exit reason, repro or app and site, counts per operation and on ruby-bench where known, and whether it is free or taken; mark unmeasured ones. Don't post a lead. Performance leads go upstream only as a built PR. A crash, wrong result or interpreter/JIT divergence without a fix becomes an issue with a minimal repro, after Thomas's OK.
* **Raw data is committed or archived before a worker reports done** ([how](data.md)), with its paths in the item's `evidence:`.

### Benchmark tables in the project's own format (Thomas, 2026-11-14)

Bodies lead with the project's own benchmark tool (T): for ruby/ruby a small `benchmark/*.yml` through `make benchmark ITEM=… COMPARE_RUBY=… OPTS="--repeat-count 10"`, with both version lines and benchmark-driver's table; for Rails and gems a short benchmark-ips or benchmark-driver script with its output. Use one pinned core and the best of N, and keep the raw output and an A/A in the record. Callgrind is at most one supporting line or small table, for what wall time can't show.

Timing for bodies and records runs on an a1.xxlarge orb (T). One exception, for records and triage of effects of 3% or more: a serial wall cohort on a1.large (pinned core, nothing else running, A/A and JIT-flat passing). Bodies, benchmark-ips and `make benchmark` always use a1.xxlarge. Timing records name the CPU model.

### Realistic sizes upstream (Thomas, 2026-11-14)

Bodies and comments cite only sizes an app plausibly has: up to about 20 params, tens to about 100 columns, ordinary values. The size sweep stays in the record.

### Learnings from byroot's follow-ups (2026-11-10)

* **Sweep sizes** for work proportional to input length: small, typical, and one input larger than the last-level cache (at least 1 MB), each with the match absent, early and late. Record the worst row, and the large row for a change that adds a pass over the input.
* **Ask every performance reviewer for the input that makes the change slowest**, and to measure it.
* **Check in `impact` that the path still runs** on Ruby master and Rails main. If not, open only with a large measured win on current releases.
* **Before patching a failing piece, ask whether it can go.** When we keep the conservative fix, the body names the smaller option.

## Review gates

### Required passes

These are Thomas's rules (T).

* **One review by the other model, then Thomas.** Opus (`anthropic/claude-opus-5-6`) or Astra (`openai/gpt-6.3-astra`) leads, and the other one reviews, as a subagent in the same orb or in its own thread. An approving pass and a `thomas` pass on the exact head make an item `reviewed`. Wait for the verdict on that head before pushing or posting, except for the verbatim replacements below; the coordinator reviews only when a thread asks. Fix confirmed findings and have the new head reviewed until no must-fix remains.
* **A second reviewer checks every new PR** before it opens, never instead of the review above, and gets a different question from the first. This is Neon (`google-vertex/gemini-4-neon`), as a subagent; reproduce its findings before acting on them, because it overstates. When Gemini refuses a run, for example because its allowance is used up, Opus takes its place, or a second Astra subagent with a different prompt. Neon is also asked for ideas before a larger design is settled (T, 2027-01-01).
* **Over 200 changed lines, several files or a new mechanism,** the review is a thermos review (`thermos-opus` or `thermos-astra`): correctness, exactness probe, maintainability, and every sentence of body, comments and commit message.
* **The brief** names the exact head, the body, the raw-data paths, the change's main risk and the questions, has every project the text cites checked for relevance and currency, and asks for a verdict. The builder first runs the exactness checklist, the probe and the suites and hands over the results; the reviewer checks them and attacks the risky parts.
* **One round finds the whole class of a bug.** Must-fixes come with exact replacement code or text. A head that adopts only those replacements word for word keeps the verdict; record both SHAs. Any other change goes back to the same subagent or thread, which stays available until the item opens or the text is posted. Nits never block. When the reviewers disagree or you are unsure, reproduce the disputed case and run another review and improvement round before the item goes to Thomas (T, 2026-12-30). Text-only reviews check claims against the data and the text rules, nothing else.
* **Extra passes are the coordinator's call**, noted in the item with the reason: Opus when OpenAI's checks stop a review, and for crash and memory-safety fixes and our own safety guards; Fable (`anthropic/claude-fable-5-2`) for hard investigations and design questions; Sol (`openai/gpt-6.2-sol`, `high`) where it helps.
* **Effort:** `high` for reviews, exactness work and hard builds, `medium` for records, reruns and small follow-ups. The coordinator runs on Astra and the watcher on Sol (T, 2027-01-02). Sol (`openai/gpt-6.2-sol`, `medium`) or Sonnet (`anthropic/claude-sonnet-5-5`) runs only mechanical threads, such as watching, scripted reruns and rebases without logic conflicts. A task that stops being mechanical goes to Opus or Astra, which also review what these threads produce for upstream or a decision. Claude threads run as plain Amp threads, not Claude Code external agents.
* **Active Record adapter or schema changes run `script/min-versions` before review** ([usage](upstream/ar-adapter-suite.md#oldest-supported-versions-2026-11-25)).

### Exactness checklist

Before review, the builder runs this against the candidate with a differential harness and reports which items it checked:

1. Singleton methods on arguments and intermediate results, private ones too, `extend`, prepended modules, `method_missing`/`respond_to_missing?`; `instance_of?` doesn't exclude them.
2. Subclasses of Hash, Array and String with their own `to_a`, `each`, `map`, `merge`, `[]=`, `include?`, `gsub!`, and with the method being replaced; `Arel::Nodes::SqlLiteral` is such a String, with Arel's own `count`.
3. Implicit conversions (`to_ary`, `to_a`, `to_s`, `to_hash`), public and private, with call counts.
4. Every call the change adds on a user-supplied object (even `equal?`, `force_encoding`) and every call base made that it skips, such as a `gsub!` that raises on a frozen String.
5. Results from user code are copied as base did, never adopted as an accumulator.
6. Mutation during conversion or iteration (live Hash or snapshot), and fibers suspended there.
7. Frozen receivers, arguments and results; exception class and message.
8. Load order and standalone `require`; configuration read before or after the work, as in base.

Accepted without a fix, except for escaping or SQL safety: global redefinition of core methods, overrides of private (nodoc) methods, internal Arrays reached through ObjectSpace.

### Claims are checked, behaviour changes are probed (Thomas, 2026-11-14)

* **Every factual claim in a body or comment is backed by a command the reviewer ran or a link it opened (T)**, recorded in the pass. An unchecked claim is cut, not softened.
* **A pass on a behaviour change includes a differential probe of old against new (T)** across input types, subclasses and duck-typed objects, and checks the documented return contract.

### Readability gate (L0–L3)

Thomas's gate for code reviews (T).

* **L0**, no harder to read: opens if exact and measurable.
* **L1**, slightly unusual but clear at once: needs a CPU gain per call outside the A/A.
* **L2**, noticeably more complex (new helper, lazy arrays, copied internals): needs an effect measurable in an app or on ruby-bench. In Rails, simplify or drop L2 changes and any change that needs more than two exactness rounds.
* **L3**, a duplicated method, a Ruby-version branch, index loops, or code that needs comments: doesn't open.

ruby/ruby also needs a measurable ruby-bench effect or a correctness repro. Two checks decide the level:

* **Describe it out loud:** before review, the author writes the changed code as plain sentences, one per line or branch, for the record and, shortened, for the body. If one is awkward, needs "except" or "unless also", or names a variable twice, refactor and measure again. A readable form that keeps most of the gain wins.
* **Cold read:** a reviewer new to the change says in one sentence what each branch does and why each condition is there. If that takes two tries, rewrite it. Each case has its own branch, no reassignment in a conditional modifier, no ternary beyond one short line, no new name used once, one why-line on a sentinel or identity check, and the diff reads like its surroundings. Record `flog` and RuboCop `Metrics/*` per touched method before and after; a rise needs a sentence in the review.

### Correctness fixes: readable first (2026-11-04)

Write it as a maintainer would. Measure only to rule out a clear slowdown on a common path, never to choose between correct shapes. The L0 to L3 performance bars don't apply; the cold read with its shape rules does. A correctness bug found along the way gets its own PR.

**Look left and right (T, 2026-12-30).** Once a bug is confirmed, search for the same mistake in neighbouring methods, in the other frameworks and in the rest of the PR that caused it, before the fix goes to review. When a sibling answers correctly, such as the same association with joins or a loaded relation, run every public method against both and list the differences: `disable_joins` looked fixed after two methods and had 40 more. The item says what you searched and found. Places that the same helper fixes go into the same PR; every other find gets its own item. A small fix for an unreleased regression opens first, and the wider fix follows as its own PR.
