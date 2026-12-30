# Random edit sequences: an edited graph against a fresh one (2026-12-30)

An editor changes one file at a time, and rubydex updates its graph. After every step the result should equal a graph
built from scratch. `edits.rb` generates 4 files and 6 steps, compares after each step and shrinks each difference.
`apps.rb` deletes a random tenth of a census app's files, compares, adds them again and compares, twice.

Setup: rubydex main b5f102a2, Ruby 4.0.9, debug builds, so debug assertions are on. "Base" is main with #1119, #1096 and
#1127 merged and RDX16 on top. Main itself aborts too often to compare: 17 of 20 apps hit "Cannot add the same exact
reference", which #1119 fixes. Release builds don't check that assertion.

`control.rb` compares two fresh graphs with opposite file order. They agree for core, alias, compact, visibility and
singleton. The control for members never finished, so differences there may include order effects.

## Result

| Run | Base | + RDX17 (e79f239746, held) | + RDX18 (03c58cd1f1, held) |
| --- | ---: | ---: | ---: |
| core,singleton,members, 500 sequences | 44 differ | 18 differ | 43 differ |
| core, 400 | 23 | 10 | 23 |
| core,singleton, 400 | 25 | 3 | 25 |
| core,visibility, 400 | 63 | 60 | 63 |
| core,alias, 400 | 91 | 89 | 91 |
| core,compact, 400 | 81 | 78 | 81 |

No sequence differs with RDX17 or RDX18 that did not differ on base. 18 apps (discourse and lago left out: slow) run
without an abort on base and with RDX18, and RDX18 changes none of their differences. `apps.rb` leaves out declarations
without definitions and references, so it can't show a lost singleton class. The app run with RDX17 was stopped early.

`lost18.rb` edits each file that defines an extended module, in 16 apps (flow and sure left out too). On base one
singleton class is lost, an anonymous one in chatwoot. With RDX18 none is.

Raw logs in lowrail-data ([data.tsv](../../../../data.tsv)): `edits-2026-12-30-final.tar.xz` for the table,
`edits-2026-12-30.tar.xz` for main, #1088 and earlier heads.

Four findings:

* **RDX16**, a process abort: a name was counted once and released twice. `audit-names.rs` over 40,024 files finds 417
  (RubyIndexer) and 312 (OperationBuilder) files on main that undercount method names, 11 per backend that undercount
  constant names, and none with the fix.
* **RDX18**, a class loses its singleton when a module it extends is edited (`livemixin17.rb`). Split off from RDX17.
  Held: reviewed and working, but rare in real apps. Its limits, all on main too: `limits18.rb`.
* **RDX17**, singleton ancestors missing after a class is reopened. Held: the last version, e79f239746 on top of RDX16,
  leaves a deleted superclass or mixin method on the subclass singleton (`held17.rb`). Five earlier versions fell to
  other regressions, all missed by the random edits:
  * 2f06ca54f3 rebuilt the singleton, so a redefined `Foo.x` became private again after an unrelated edit (`rdx17.rb`).
  * 98ca5af3d8 kept the singleton whenever no definition was detached, so methods stayed on the old owner when an alias
    moved (`moved17.rb`).
  * 88e8aa233b also kept singletons that descend from the reopened namespace. A deleted mixin method stayed and hid a
    diagnostic (`stale17.rb`).
  * 9b66376e31 dropped the singleton of a class when a module it extends was edited. Main has that bug too when both
    files were indexed together (`livemixin17.rb`), see RDX18.
  * 5400493438 invalidated the whole class for that, which changed visibility two extends away (`transitive17.rb`).

  fa088e4aa3 without RDX16 loses `Foo.x` after `extend self` is removed (`descendants17.rb`), because of the miscount
  RDX16 fixes. The other cases in that file match main once the `extend` is indexed from the start (`joint17.rb`).
* **#1088**, another contributor's open PR, aborts on a plain first index. An earlier base contained it, and that caused
  the aborts in sure and mastodon. Alone on main it aborts on mastodon and on sure without a tenth of its files; main
  doesn't. Two reduced cases: `pr1088.rb`. [Comment](pr1088.md),
  [posted 2026-12-30](https://github.com/Shopify/rubydex/pull/1088#issuecomment-8217911380).

## Differences left, no fix started

* A placeholder survives after `class Foo::Bar` is deleted: open issue #718. The most frequent kind.
* A missing mixin or superclass appears later while a top-level constant of the same name exists: the reference keeps the
  top-level target.
* `private` or `private_constant` in another file is not applied again when its target is added or edited.
* A superclass found through an `include` stays after that `include` is removed.

`cases.rb`, `singleton.rb`, `names.rb` and `strings.rb` hold named cases, `group.rb` groups shrunk ones, and
`fresh-min.rb` shrinks an abort on a plain index.
