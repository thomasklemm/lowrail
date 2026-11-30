| app | workload | mode | main Ir/op | A/A | branch Ir/op | change | JIT-flat (m, m2, b) |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| blog | POST article invalid (422) | interpreter | 15774144 | +0.28% | 14717780 | -6.83% | true true true |
| blog | POST article invalid (422) | yjit | 9392837 | -0.96% | 8651166 | -7.45% | false false false |
| hackatime | PATCH username invalid (Inertia 422) | interpreter | 38759270 | -0.03% | 38517741 | -0.61% | true true true |
| hackatime | PATCH username invalid (Inertia 422) | yjit | 24302892 | +0.00% | 24403585 | +0.41% | false false false |
| pingcrm | POST contact invalid (Inertia errors) | interpreter | 9900492 | -0.03% | 9689270 | -2.12% | true true true |
| pingcrm | POST contact invalid (Inertia errors) | yjit | 6161386 | -0.30% | 6019161 | -2.16% | true true true |
| react-starter-kit | PATCH profile invalid (Inertia errors) | interpreter | 6632334 | -0.16% | 6541656 | -1.29% | true true true |
| react-starter-kit | PATCH profile invalid (Inertia errors) | yjit | 4030603 | -0.25% | 3958817 | -1.66% | true true true |
| redprints-cfp | POST proposal invalid (Inertia errors) | interpreter | 11581819 | -1.18% | 10390559 | -9.76% | true true true |
| redprints-cfp | POST proposal invalid (Inertia errors) | yjit | 6257718 | -0.11% | 5688361 | -9.05% | true true true |
