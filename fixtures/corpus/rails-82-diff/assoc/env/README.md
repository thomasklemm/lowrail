# Running the association differential

The scripts expect this layout: Rails worktrees at `~/src/assoc-81` (8-1-stable `0a79505032`), `~/src/assoc-main`
(main `6bbb7b4a3a`) and `~/src/assoc-bis` (for bisects), and `~/src/assoc/{81,main,bis}/Gemfile` copied from the
Gemfiles here (bis: main's plus `connection_pool`). Ruby 4.1.0 from `script/install-ruby`; PostgreSQL and MariaDB
running with databases `lowrail_assoc_{81,main}_{default,aa,lpr,targeted}` and `lowrail_assoc_repro` for the current user.

    run.sh TREE ADAPTER [default|aa|lpr]   harness.rb, outputs in ~/src/assoc/out/TREE-ADAPTER-CONFIG.{tsv,sql,alloc}
    runt.sh TREE ADAPTER                   targeted.rb, outputs in ~/src/assoc/out/t-TREE-ADAPTER.*
    bisect-all.sh CHECK...                 bisects bisect/checks.rb checks between the merge base and the main pin
    ruby ../cmp2.rb ~/src/assoc/out        canonical comparison with the A/A filter; ../oracle.rb against lazy loading
