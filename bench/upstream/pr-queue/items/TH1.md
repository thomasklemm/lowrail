---
id: TH1
thread: T-5e754e19-99b0-4e8f-a99e-54e33d83686f
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Action View / Action Pack, TranslationHelper
reviewer: "rafaelfranca / byroot"
branch: thomasklemm/th-skip-html-safe-hop
head: "77c497bd485bb03515894d1ecf000d95aed1de1e"
base: main
built_on: "4f118f79db"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
impact: "Skips ActiveSupport::HtmlSafeTranslation.translate for non-HTML keys in TranslationHelper#translate and AbstractController::Translation#translate (-1 Hash/call; rubygems.org 6/6 HTML workloads -64.0 median / -107.8 min objs/req; view t(:hello) 21,541 -> 20,743 Ir -3.7% A/A 0.24%). Held because Ruby 4.0.10 YJIT wall-time on view t(:hello) (-4.1% [-5.3%, +0.2%]) and view t(:greeting, name:) (-1.4% [-4.0%, +1.3%]) include 0, while view t(:greeting_html, name:) regresses +2.4% [+0.7%, +5.5%] from checking html_safe_translation_key? twice."
evidence: [bench/upstream/th1/2026-12-21/cg-yjit, bench/upstream/th1/2026-12-21/wall-yjit]
rank:
risky: false
pr:
state: held
note: "2026-12-21: held by design after wall-time measurement. Avoiding the +2.4% HTML-safe regression would require adding a cross-gem internal helper on ActiveSupport::HtmlSafeTranslation, which is too much coupling for a small (~3-4%) view wall-time effect that overlaps zero."
ownership:
passes:
  - {reviewer: thermos, head: "77c497bd485bb03515894d1ecf000d95aed1de1e", date: 2026-12-21, verdict: approve, open: "semantically exact; flagged double html_safe_translation_key? check on HTML-safe keys, which wall-yjit measured at +2.4%"}
---

# Skip `HtmlSafeTranslation` wrapper for non-HTML keys in translate helpers

Held: saves 1 keyword Hash per non-HTML `t(...)` call (−64.0 median / −107.8 min objects/req on `rubygems.org`, −3.7% Callgrind `Ir`), but YJIT wall-time on view `t(:hello)` (−4.1% [−5.3%, +0.2%]) overlaps zero and HTML-safe keys regress +2.4% [+0.7%, +5.5%] from the double `html_safe_translation_key?` check.
