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

| Run | Base | Base + RDX17 (fa088e4aa3) |
| --- | ---: | ---: |
| core,singleton,members, 500 sequences | 44 differ | 19 differ |
| core, 400 | 23 | 10 |
| core,singleton, 400 | 25 | 3 |
| core,visibility, 400 | 63 | 60 |
| core,alias, 400 | 91 | 89 |
| core,compact, 400 | 81 | 78 |
| 18 apps (discourse and lago left out: slow) | no abort | no abort, 1 to 2 differences fewer in 2 apps |

No sequence differs with RDX17 that did not differ on base.

Raw logs: `edits-2026-12-30.tar.xz` in lowrail-data ([data.tsv](../../../../data.tsv)).

Three findings:

* **RDX16**, a process abort: a name was counted once and released twice. `audit-names.rs` over 40,024 files finds 417
  (RubyIndexer) and 312 (OperationBuilder) files on main that undercount method names, 11 per backend that undercount
  constant names, and none with the fix.
* **RDX17**, singleton ancestors missing after a class is reopened. Two heads were rejected. 2f06ca54f3 left only 7 of
  44 differences, but it rebuilt the singleton, which turned a redefined `Foo.x` private again after an unrelated edit
  (`rdx17.rb`). 98ca5af3d8 kept the singleton whenever no definition was detached, so methods stayed on the old owner
  when an alias moved (`moved17.rb`). fa088e4aa3 marks the refresh in the queue item; main gets both cases right too.
  The random edits missed both regressions. The reviewer found them.
* **#1088**, another contributor's open PR, aborts on a plain first index. An earlier base contained it, and that caused
  the aborts in sure and mastodon. Alone on main it aborts on mastodon and on sure without a tenth of its files; main
  doesn't. Two reduced cases: `pr1088.rb`. [Draft comment](pr1088.md), not posted.

## Differences left, no fix started

* A placeholder survives after `class Foo::Bar` is deleted: open issue #718. The most frequent kind.
* A missing mixin or superclass appears later while a top-level constant of the same name exists: the reference keeps the
  top-level target.
* `private` or `private_constant` in another file is not applied again when its target is added or edited.
* A superclass found through an `include` stays after that `include` is removed.

`cases.rb`, `singleton.rb`, `names.rb` and `strings.rb` hold named cases, `group.rb` groups shrunk ones, and
`fresh-min.rb` shrinks an abort on a plain index.
