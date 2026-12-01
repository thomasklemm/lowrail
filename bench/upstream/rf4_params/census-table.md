| App | Workload | Base Ir/op | Objects/op | rf4base2 Ir | rf4base2 obj | rf4tail Ir | rf4tail obj | rf4memo Ir | rf4memo obj | rf4nopost Ir | rf4nopost obj |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | GET articles | 9797642 | 2159.7 | -0.14% | -1.5 | -0.15% | -2.8 | +0.01% | +0.3 | -0.30% | -7.1 |
| blog | GET article | 9131245 | 2005.8 | -0.02% | -4.1 | +0.09% | +8.9 | -0.08% | +1.2 | -0.01% | -2.3 |
| blog | GET article edit | 6855879 | 1714.8 | +0.07% | +1.6 | +0.37% | +1.6 | +0.01% | +2.1 | +0.22% | -0.5 |
| blog | GET articles.json | 5064367 | 1207.7 | +0.01% | +0.0 | +0.03% | +0.0 | -0.45% | +0.0 | +0.03% | +0.0 |
| blog | GET article.json | 3060311 | 724.7 | -0.02% | +0.0 | +0.04% | +6.7 | -0.59% | +0.0 | +0.03% | +0.0 |
| blog | PATCH article (redirect) | 6197450 | 1594.1 | +0.03% | +7.0 | +0.06% | +0.5 | -0.40% | +13.1 | +0.22% | +9.3 |
| blog | POST article invalid (422) | 16046996 | 4187.8 | -0.03% | -3.4 | +0.03% | -3.6 | -0.26% | -4.1 | -0.07% | -9.0 |
| blog | POST comment (redirect) | 8387130 | 2057.8 | -0.08% | -24.5 | +0.20% | -17.3 | -0.35% | +29.0 | +0.15% | +49.9 |
| blog | PATCH article.json | 5282638 | 1165.5 | +0.07% | +0.0 | +0.06% | +0.0 | -0.56% | +0.0 | +0.09% | +0.0 |
| blog | perform Turbo::Streams::ActionBroadcastJob | 3481055 | 1708.5 | +0.10% | +15.0 | +0.02% | -75.4 | +0.03% | -684.8 | -0.02% | +122.1 |
| redprints-cfp | GET home | 6495716 | 1760.5 | -0.02% | -9.1 | -0.23% | -5.5 | -0.25% | -13.9 | -1.40% | -20.9 |
| redprints-cfp | GET proposals | 7662635 | 1988.2 | -0.17% | -3.5 | +0.24% | +5.3 | -0.27% | -2.6 | -0.02% | -0.4 |
| redprints-cfp | GET proposal | 10396460 | 2327.5 | +0.13% | +4.9 | +0.31% | +10.0 | -0.06% | +1.5 | -0.09% | -2.9 |
| redprints-cfp | GET proposal edit | 10593246 | 2394.7 | +0.13% | +5.2 | +0.03% | +0.8 | -0.01% | +3.8 | +0.04% | +2.1 |
| redprints-cfp | GET proposals (Inertia JSON) | 6568315 | 1660.8 | +0.31% | +6.9 | +0.14% | +2.6 | +0.04% | +4.6 | +0.46% | +6.7 |
| redprints-cfp | PATCH proposal (Inertia redirect) | 10078332 | 1944.6 | +0.29% | +9.4 | +0.06% | +1.3 | -0.72% | +4.3 | +0.19% | +6.0 |
| redprints-cfp | POST proposal invalid (Inertia errors) | 11726380 | 2730.7 | +0.16% | +2.8 | +0.03% | -2.2 | -0.28% | -0.5 | -0.11% | -5.1 |
| redprints-cfp | deliver ProposalMailer#proposal_submitted | 5615966 | 2010.0 | -0.02% | +0.2 | +2.15% | -6.5 | +2.15% | +0.0 | +2.23% | +1.2 |
| react-starter-kit | GET home | 8022878 | 2229.6 | +0.08% | +1.2 | -0.18% | -5.3 | -0.31% | -4.6 | -0.15% | -6.1 |
| react-starter-kit | GET dashboard | 8018911 | 2235.1 | -0.07% | -8.9 | +0.06% | -0.3 | -0.38% | -7.0 | -0.06% | -9.1 |
| react-starter-kit | GET settings profile | 8014156 | 2224.6 | -0.03% | -1.2 | +0.24% | +5.6 | -0.13% | -0.2 | -0.06% | -3.3 |
| react-starter-kit | GET settings sessions | 8910059 | 2370.9 | -0.33% | -9.1 | -0.05% | -3.0 | -0.29% | -4.4 | -0.25% | -7.5 |
| react-starter-kit | GET dashboard (Inertia JSON) | 6085741 | 1682.6 | +0.04% | -7.9 | +0.08% | -0.7 | -0.02% | -4.3 | +0.37% | +3.7 |
| react-starter-kit | PATCH profile (Inertia redirect) | 6615579 | 1663.5 | -0.81% | -12.1 | -0.77% | -10.8 | -0.92% | -9.3 | -0.22% | -1.1 |
| react-starter-kit | PATCH profile invalid (Inertia errors) | 7007336 | 1877.7 | +0.16% | +2.9 | -0.17% | -4.3 | -0.15% | +1.8 | +0.42% | +7.0 |
| react-starter-kit | deliver UserMailer#email_verification | 4502618 | 1526.5 | +0.02% | +0.2 | +0.05% | +0.2 | -0.01% | +0.2 | +0.02% | +0.1 |
