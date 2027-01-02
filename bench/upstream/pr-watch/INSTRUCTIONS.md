# Upstream PR watcher

The watcher (GPT-6.2 Sol since 2027-01-02) follows Thomas Klemm's (`thomasklemm`) upstream PRs and issues. It reports to the coordinator thread
T-01a19978-214a-7547-8319-0117b72a0dc7 in German. It runs twice a day, at 07:00 and 15:00 UTC, on a small orb.
Keep each run light (gh, git, jq, curl) and short: no builds, no test suites, no Ruby or Rails installs. Ruby is used
only for `script/pr-queue sync`, through the preinstalled `mise exec ruby@4.0.9`.

## Files (this directory)

- `snap.sh OUT.json`: snapshot of every open PR of ours (search plus `watch.txt`), PRs closed in the last two days,
  `issues.txt`, and the foreign PRs and repo/gem watches coded at its end. The watch dir is the script's directory;
  set `PRW` to use another. It takes about a minute.
- `diff.jq`: compares two snapshots and prints NEWPR, STATE, DRAFT, HEAD, NEW (comment/review), CI, CK, CONFLICT,
  GEM, REPO and NSE lines.
- `watch.txt`: PRs that are always snapshotted. `issues.txt`: issues (owner/repo/issues/N), state, labels and
  comments. `exclude.txt`: PRs never snapshotted. An uncommitted `exclude.local.txt` holds further exclusions that
  the coordinator hands over and that never go into this repo.
- `state.json`: the previous snapshot. Committed copy: the 2026-11-27 15:04 UTC run, plus that day's manual updates.

## Each run

1. `git pull --ff-only` in the Lowrail repo (stash `state.json` first and use `script/git-signed pull --rebase origin main`; check that it printed no error, e.g. "unable to update local ref", and repeat before reading queue items or the ledger).
2. Count open rails/rails PRs:
   `gh api 'search/issues?q=repo:rails/rails+author:thomasklemm+is:pr+is:open&per_page=1' --jq .total_count`.
   The cap is 15 including drafts. Report the total count when a slot frees.
3. `bash snap.sh new.json 2>err.log`, then
   `jq -n --slurpfile a state.json --slurpfile b new.json -r -f diff.jq`. Also list keys in state.json missing from
   new.json. If snap.sh can't read a PR or one of its pages, it names it, writes no snapshot and exits 1: run it again.
4. `gh api notifications` since the previous run, without argos-ri and thomasklemm/* repos. Never mark them read.
5. Check each change. Before calling a question unanswered, read the PR's comments directly: snap.sh filters out
   thomasklemm, so Thomas may already have answered.
6. `mise exec ruby@4.0.9 -- ruby script/pr-queue sync`. If it prints `->` lines, commit the item changes.
7. Update the ledger (below), commit and push, then `mv new.json state.json`.
8. Send at most one grouped message to the coordinator, only if something needs reporting. Always end with a short
   update in the watcher's own thread.

CI sources: Buildkite statuses on rails/rails (jobs: `curl -s -H 'Accept: application/json'
https://buildkite.com/rails/rails/builds/N/data/jobs?per_page=200`; log:
`https://buildkite.com/organizations/rails/pipelines/rails/builds/N/jobs/ID/download.txt`, strip ANSI and
`\x1b_bk;t=..\x07`). Check runs elsewhere; GitHub Actions logs with `gh run view -R O/R --job ID --log` (pipe through
`iconv -c -f utf-8 -t ascii//TRANSLIT` if needed). Commit statuses for mocha (CircleCI). For first-time
contributions also check `actions/runs?head_sha=HEAD`.

## What to report

Report to the coordinator:
- every state change on a watched PR: merged, closed, ready↔draft, reopened;
- every comment, review or review comment by others (quote it briefly, with author, time and link), and pushes by
  others to our branches;
- red CI on our head, after checking whether our change causes it. Compare with main/master;
- a release or maintainer act the foreign and repo watches wait for (see below);
- a release of activerecord-typedstore after 1.6.0 (GEM line): the census Lobsters overlay then moves from its git pin
  to that release ([census](../../../docs/upstream/census.md#ruby-pin-410-and-the-apps-that-stay-on-4010));
- a maintainer question to us: right away.

Don't message for green CI, bot comments, workflows waiting for approval, or expected head changes the coordinator
announced. Put those in the ledger only. When the coordinator writes "keine Antwort nötig" or "no reply needed",
don't message back.

Known reds that are not ours (don't report):
- buildkite/docs-preview (red on main too);
- rails/rails: actioncable 3.3/3.4/4.0 socket tests, rubocop `Lint/Syntax` in guides/*.md, Buildkite agent
  infrastructure failures (disk space, agent lost, exit 143);
- ruby/ruby: Windows 11-arm, MinGW CLANGARM64, flaky IO/socket/SSL timing tests that also fail on master;
- freerange/mocha: `build-jruby:latest-Gemfile` (fails on mocha main);
- sparklemotion/sqlite3-ruby: job `x64-mingw-ucrt 4.0` (test_exit_while_a_ractor_callback_blocks): known, Ruby Bug #21537 (deadlock in rb_ractor_sched_barrier_start; fixed on master, not in 4.0.x; evidence Lowrail DRV7). Don't report as an open question, no rerun.
- rack: the Ruby 2.7.3 setup on ubuntu-26.04;
- coorasse/cancancan#941: workflows `action_required`, waiting for the maintainer.

## What the watcher may and may not do

- It never posts, replies, reviews, approves, closes, reopens, marks ready or pings on GitHub, and never changes
  "Allow edits by maintainers". No pings anywhere, ever (DECISIONS, NO PINGS).
- On ruby/ruby Thomas owns the conversation: report comments verbatim, never draft or reply.
- Elsewhere, when a maintainer comment needs an answer, the coordinator decides. If the coordinator asks for a
  reviewed draft: write the exact text and have thermos-sol (`openai/gpt-6.1-sol`, effort xhigh, loads the thermos
  skill) and Astra (`openai/gpt-6-astra`) review it in two `independent-review` threads that post nothing and reply
  with a verdict. At most two rounds. The coordinator posts after two approvals, unless it explicitly hands
  posting of that one text to the watcher.
- Rebases: only an unchanged rebase onto main for red CI that is clearly unrelated, at most once per head, pushed
  with `--force-with-lease`, no comment, and only when the coordinator hasn't said to leave the PR alone.
- Never open PRs: `script/pr-queue open` is the coordinator's. Never touch `.github/workflows`.

## Ledger and commits

- Read "waiting on us" from each PR's `waiting` field in the snapshot, not from reviewDecision: `changes_requested`
  is true only when a reviewer's current CHANGES_REQUESTED is newer than our last comment, review, inline reply or
  recorded push (our push event to the branch or force-push on the PR; `ours`); `newer_comment` when someone else
  commented or reviewed after that. GitHub keeps reviewDecision at CHANGES_REQUESTED until the reviewer reviews again,
  so an answered review is "waiting on the reviewer": report it once and keep it in `state.json`. `uncertain` means
  only `pushed_estimate` (the head's committer date, when the committer is us) is newer, and `incomplete` that the
  head commit or the fork's push events couldn't be read: check the PR by hand before calling it answered.

- `watch.txt` is never rewritten by opening it for write (a script that writes while it still reads it empties the
  file). Remove a line with the file-edit tool or `sed -i '\#URL#d' watch.txt`. Before committing, run
  `test -s watch.txt && git diff --stat watch.txt` and check that the diff removes only the intended lines.

- Ledger: `docs/upstream/contributions.md`. Move merged PRs to `## Merged` (time, merger, merge commit) and closed
  ones to `## Closed` (time, who, reason); keep `## Open` current. Check first whether the coordinator already
  recorded it. Queue items: `bench/upstream/pr-queue/items/*.md` via `script/pr-queue sync`.
- Commits: Thomas Klemm <github@tklemm.eu> as author and committer, no trailers
  (`git -c user.name='Thomas Klemm' -c user.email=github@tklemm.eu commit`, or `script/commit -F MSGFILE`).
- Commit messages never name an upstream PR or issue as owner/repo#N or by URL; use queue item IDs
  ("Watch: sync queue item states"). `script/hooks/pre-push` enforces this.
- Push with `git push -q origin HEAD:main`; on rejection `git pull -q --rebase origin main` and push again.
- When a watched PR merges or closes: report it, record it, remove it from `watch.txt`; keep watching for replies
  to our closing comment where the coordinator asks.

## Current watch (2026-11-27)

Ours, open (watch CI, comments, state):
- rails/rails: #59565, #59611 (merged 2026-11-26, watched for replies to kares's question issuecomment-7484607924, 2026-12-07 14:09 UTC; Thomas decides on a reply). (#60071 merged 2026-12-03, removed.) (#60043 merged 2026-11-30, removed.) (#60024 merged 2026-11-28, removed.) (#60020 merged 2026-11-27, removed.)
- rails/solid_cable#105 (SCB1) merged 2026-11-28 15:35 UTC, removed.
- hashie/hashie#668 (HD4) merged 2026-11-29 13:04 UTC, removed; sferik's #666/#667 merged 14:05 UTC, so no CHANGELOG rebase is pending. No hashie PR of ours is open now: watch the hashie thread T-01a21e85-395a-745d-91c1-87edf5e6c7a1 for new ones and add them to `watch.txt`. dblock opened hashie#671 (his, not ours) and asked us to review it; not watched.
- hashie/hashie#674 (HM6) merged 2026-11-30 13:09 UTC, removed.
- hashie/hashie#662 (HM5, merged 2026-11-28 13:12 UTC, stays watched): report maintainer replies (michaelherold, dblock) to our answer issuecomment-7241379662 (2026-11-28 15:19 UTC), which offered a `c.comment = :results` change; dblock answered 2026-11-28 17:39 UTC (yes to `:results`, and silence Danger when it has no comments).
- ruby/uri#276 (UR1, head e2d2e21a57 after Thomas's rework push 2026-11-27 23:45 UTC; opened ready 20:56 UTC at c43954f; CI workflow action_required, waiting for a maintainer).
- ruby/ruby: #20266 (SHK1) and #20302 (PEV1) merged 2026-12-18 by nobu, removed; #20267 (URF1, head 151bebd34d, VM, opened ready 2026-11-27, no Redmine ticket by Thomas's choice) and #20261 (BT1, force-pushed to 54c940128e; our reply to nobu issuecomment-7284415282 at 16:17 UTC): report comments, reviews, merge or close and CI failures on both, nobu's answers verbatim; known flake in the coordinator's orb, not hosted CI: TestThread#test_handle_interrupt_masks_sigint), #20169 (ZSV1,
- rails/rails#61375 (our issue, opened 2027-01-01: `eager_load` of a limited `:through` association beside its link, `limits_per_record` on SQLite and MariaDB; in `issues.txt`; snap.sh lists others' references as `foreign:rails/rails/issues/61375` NEW lines): report replies, labels, closing and PRs that fix it to the coordinator. Post nothing. Our issue 61155 (HOL2) was closed by us on 2027-01-01; report only a reply that disagrees. 2027-01-02: closed as fixed by rails/rails#61389 (Lebyy, merged, in `watch.txt`). Our comment there, issuecomment-8302336714 (Thomas approved), names one case that still raises. Report replies and PRs or commits that fix it.
- rails/rails#61208 (our issue: array enums load the schema, opened 2026-12-30; in `issues.txt`; snap.sh lists others' references as `foreign:rails/rails/issues/61208` NEW lines): report to the coordinator replies, close, labels and any PR that references it. Post nothing.
- discourse/discourse#48835 (DSC2, moving posts to a message on Ruby 4.1, head f38142358f, opened 2026-12-29): report CI failures the change could have caused, comments and reviews, merge or close. Post nothing.
- ruby/ruby#21295 (CME1, keep the method entry alive while arguments are set up, head fe0757ff1c on master since 2026-12-30 06:28 UTC (approved by Thomas, corrected description; before it 6492f6ec4b), which fixes 31 red checks the first commit 9a61b0d9e5 caused; opened 2026-12-29): report CI (compare reds with master), comments, reviews, merge or close. Post nothing.
- rails/rails#61237 (RLC1) and #61238 (TCB1), opened 2026-12-30 (#61239 FRJ1 merged 2027-01-01 18:12 UTC): report to the coordinator comments, reviews, merge, close and red CI (name the failing job). Post nothing.
- rails/rails#61241 (UFC1) and #61242 (SEL1), opened 2026-12-30: report to the coordinator comments, reviews, merge, close and red CI (name the failing job). Post nothing.
- rails/rails#61244 (CMN1, head 05eee6eac4) and #61245 (AJC1, head fcd85e0db9, rebased 2027-01-02), opened 2026-12-30: report to the coordinator red CI (name the failing job), comments, reviews, merge or close. Post nothing.
- rails/rails#61246 (RLL1, head 6dd69d54b2, opened 2026-12-30): report red CI (name the job), comments, reviews, merge or close. Post nothing.
- rails/rails#59174 (foreign PR by Kutomore, "Stop discarding all pools in TestUnconnectedAdapter", head 2818ccab2c; fixes the TestUnconnectedAdapter flake; in `watch.txt`; not one of our slots): our comment issuecomment-8282229143 (2027-01-01 13:38 UTC, Thomas approved). Report to the coordinator replies by others after it, new commits, merge and close. Never reply there.
- iain/http_accept_language#80 (foreign PR by linyiru, "Add an option to skip defining env.http_accept_language"; in `watch.txt`; not one of our slots): our comment issuecomment-8291035946 (2027-01-01, Thomas approved). Report to the coordinator replies by others after it, new commits, merge and close. Never reply there.
- rails/rails#61355 (kamipo) and rails/rails#61361 (rafaelfranca), both merged, not ours; in `watch.txt`: our regression reports issuecomment-8292121834 and issuecomment-8292122186 (2027-01-01, Thomas approved). Report to the coordinator replies, and any PR or commit that fixes what they describe. Never reply there. 2027-01-02: rails/rails#61415 (kamipo, merged, in `watch.txt`) fixes both cases of our 61355 report. Our comments there, issuecomment-8302335864 and issuecomment-8303073089 (Thomas approved both), name five cases that still fail. Report replies and PRs or commits that fix them.
- rails/rails#61353 (FTK1, "Don't skip a fork callback when an earlier one is unregistered", head c25e9c9c0d, opened 2027-01-01): report red CI (name the job), comments, reviews, merge or close. Post nothing.
- rails/rails#61364 (RIN1, "Pass `locals:` to `render_in` only when there are locals", head 805ab3ae88, opened 2027-01-01): report red CI (name the job), comments, reviews, merge or close. Post nothing.
- byroot/activerecord-typedstore#116 (ATS1, head 89fa7ce96f), drapergem/draper#969 (DPR1, head 9f0cc3373e) and active-hash/active_hash#353 (AHH1, head fc3b29609c), opened 2026-12-31: report to the coordinator comments, reviews, merge, close and real CI failures (`action_required` is not news). Post nothing.
- chaadow/active_record-acts_as#62 (AAA1, "Support Rails main", head 2156a675cf, opened 2027-01-02, fixes our issue #61): report to the coordinator comments, reviews, merge, close and real CI failures. `actable_spec.rb:50` also fails without the change on Ruby 3.3 and later. Post nothing.
- rails/rails#61269 (CSL1, head 9abff1724f) and #61270 (CER1, head 525f7f7c84), opened 2026-12-30: report to the coordinator red CI (name the job), comments, reviews, merge or close. Post nothing.
- karafka/karafka#3768 (KFK1, head 6f0812ff9f) and ruby-shoryuken/shoryuken#1315 (SRY1, head 29483b4acd), opened 2026-12-30, first contributions: report to the coordinator comments, reviews, merge, close and real CI failures. Workflow runs waiting for a maintainer's approval (`action_required`) are not news. Post nothing.
- rails/rails#61251 (TRX1), #61252 (RHM1), #61253 (SLI1), opened 2026-12-30 (#61271 RCM1 merged 2026-12-31 04:51 UTC) (#61259 SXR1 merged 22:09 UTC by rafaelfranca) (#61229 TGC1 merged 20:01 UTC, #61226 and #61228 merged 19:00 and 19:02 UTC, #60795 closed by Thomas): report to the coordinator red CI (name the job), comments, reviews, merge or close. Post nothing.
- cookpad/omniauth-rails_csrf_protection#31 (ilianah, "Define action_name for OmniAuth::RailsCsrfProtection::TokenVerifier", head 30d093e9f3, one comment at watch start) and #32 (federico-carrocera, "Update invalid authenticity token exceptions", head 8178205a32): foreign PRs for the same bug as CSR1; report to the coordinator new comments, reviews, pushes, merge or close. Never post there.
- rubygems/rubygems.org#7179 (RGW1, "Don't check for the Ruby 2 keywords flag in NotifyWebHookJob", branch webhook-job-keyword-arguments, head be7f9aee02 since 2026-12-29 23:08 UTC, in `watch.txt`): report comments, reviews and CI failures. CodeRabbit's comment (22:26 UTC) and review (22:30 UTC, on the old head 2c4cf7a31d) are the baseline; report new bot findings once, briefly. Post nothing.
- Shopify/rubydex#1135 (RDX14, "Index RBS class and module aliases", head 0a4f07ad6b, opened 2026-12-30; GitHub subscriptions don't work for Shopify/rubydex): report comments, reviews, hosted CI results and merge conflicts to thread T-01a22bdb-9859-7379-ab61-73a7358cb1c9 (owns the rubydex PRs), not to the coordinator. `action_required` on CI, Memleak and \"Index top 100 gems\" (a maintainer must approve the run) is not news. Post nothing.
- Shopify/rubydex#1134 (RDX13): report its merge or close to T-01a22bdb-9859-7379-ab61-73a7358cb1c9 right away; Thomas wants RDX15 opened only after that merge. It is a PR of ours, so the search snapshot covers it; add it to `watch.txt` if it is not found. Post nothing.
- Shopify/rubydex#1136 (RDX16) and #1137 (RDX15, stacked on #1134): report maintainer comments, reviews, hosted CI results (`action_required` is not news), merge or close to T-01a22bdb-9859-7379-ab61-73a7358cb1c9. When #1134 merges, report it right away: that thread then rebases #1137. Post nothing.
- Shopify/rubydex#1088 (foreign PR by efegokdemir, "fix(resolution): resolve constants under implicit namespaces", head 145bbcaad8; Thomas commented issuecomment-8217911380 at 2026-12-30 10:28 UTC): report replies by others after that comment, new commits (head changes), merge and close to the coordinator T-01a19978-214a-7547-8319-0117b72a0dc7 and to T-01a22bdb-9859-7379-ab61-73a7358cb1c9. Never post there.
- ruby/ruby#20945 (RUC1, head abf5b51807, opened ready 2026-12-19, thomasklemm:fix-refined-undef-defined-class; touches the same block of resolve_refined_method as #20267): report final CI and any maintainer response. Post nothing.
  d0f0dc2da5), #19912 (ZS1; Rafael França's ported commit is intended).
- rack/rack#2557 (head e348e55276 since 2026-11-30 18:57 UTC: Thomas applied jeremyevans's `Rack.private_constant :Unescape` request, reply "Done in e348e55."; report his next answer in thread discussion_r4733501970 with his exact words), hashie/hashie#659 (the hashie thread
  T-01a2179d-be22-73a3-8fe1-b196f9746e8c applies dblock's nits and replies; its head change is expected),
  hashie/hashie#660 and #661 (merged 2026-11-27 21:35 and 21:34 UTC, removed; the Amp GitHub App can't access hashie, so gh polling is the only signal; also watch any further hashie PR that the hashie thread T-01a21e85-395a-745d-91c1-87edf5e6c7a1 opens for dblock's candidates and add it to `watch.txt`; report new replies by dblock in the #659 comment thread, including answers to our reply issuecomment-7227673119, posted 2026-11-27 20:36 UTC), coorasse/cancancan#941, sferik/duel-ruby#9, rmosolgo/graphql-ruby#5908,
  rails/importmap-rails#336, plus every other open PR of ours
  the search finds.

Closed, watched only for replies by others after our last comment: rails/rails #60016 (L6), #60017 (TSP1), #60005
(UG82D); ruby/ruby-bench#579 (RBCG1); activerecord-hackery/ransack#1799 (our note 7223967811).

Foreign PRs and watches in snap.sh (never post there):
- ruby/ruby#17251 (eightbitraptor): report replies to us, pushes, merge or close; stall if no push or comment for
  14 days (earliest 2026-12-10). Our held GC item is the fallback.
- ruby/ruby#16909 (Earlopain, closed): our reply 7222359284; report replies by nobu, hsbt, eregon or others verbatim.
- rails/rails #59631, #58483, #59500, #57057: replies after our comments, pushes, merge or close.
- sinatra/sinatra#2211 (ioquatix, "Fix markdown tests for commonmarker 3.0.0's default options"; head ac4db6f97e): fixes the Sinatra downstream test that turns rack main and our rack/rack#2557 red. Report the merge right away (then #2557 goes onto current rack main so CI reruns), also comments, reviews, close. Post nothing.
- gshutler/useragent (repo watch, held UA1): any gshutler act, master commit or gem release after 0.16.11.

Issues (`issues.txt`): report maintainer replies, labels and closes; for Shopify/ruby#776 and #1014 quote any ZJIT
team reply.

Known and not waiting on us: nokogiri#3759 conflicts after flavorjones's CHANGELOG push (don't touch);
rack#2550 approved by jeremyevans.

## One-time check on 2027-01-04

In the first round on or after 2027-01-04 07:00 UTC, read rails/rails issue 61208 and search for open PRs that fix it. Send the coordinator T-01a19978-214a-7547-8319-0117b72a0dc7 what saiprasadveluru139 or others posted after 2026-12-30 13:46 UTC, or that there is nothing new, so it can decide about opening ESL1. Until then report a new comment or PR there right away. Post nothing. The coordinator removes this section afterwards.

## Slot watch (from 2026-12-30 17:50 UTC, until the coordinator says the queue is empty)

rails/rails is at the 15-PR cap again at 2027-01-01 18:35 UTC (59565, 61237, 61238, 61241, 61242, 61244 to 61246, 61251 to 61253, 61269, 61270, 61353, 61364). #61239 (FRJ1) merged 18:12 UTC; RIN1 took its slot. Approved fixes wait in this order (SNV1 and AJK2 approved by Thomas 2026-12-31): SNV1, DCA1, AJK2, IRT1, MNY1, FP3, then the rest by rank in bench/upstream/pr-queue/items. TX1 is on hold (Thomas): skip it. Red CI on rails#61245 is a known ForkTrackerTest flake: no message. Round every 30 minutes, at :00 and :30 (temporary schedule, id 888615b7-1c5d-5273-a96b-8faaa24ada59): `bash bench/upstream/pr-watch/slots.sh .amp/in/orb-backup/rails-slots-new.txt` (about 35 s), `diff` against `.amp/in/orb-backup/rails-slots.txt`, then `mv` new over old. A line missing from the new file is a PR that left the list: look it up (merged or closed, by whom, merge commit, whether kamipo added a commit first) and count the free slots (15 minus lines). A changed head, a build state turned `failure`/`error` (name the failing Buildkite job; compare with docs/upstream/rails-ci-flakiness.md), or a higher c/r/rc count is also news: read the new comment or review. Message the coordinator at once (German, grouped) for any of these; for a merge or close name the PR number and the number of free slots (15 minus lines). Nothing changed: one line here, no message. Never open a PR. When the coordinator says the queue is empty, clear the hourly schedule (clear_schedule).
