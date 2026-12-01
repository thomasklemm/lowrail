| Workload | Mode | calls | Ir per request, base → head | whole request | outside malloc | saved outside malloc (predicted) | predicted | objects base / head | gate |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| blog `GET article` | ZJIT (master) [try] | 101 | 5,463,173 → 5,385,978 | −1.41% (A/A 1.43%) | −0.84% (A/A 0.37%) | 44,040 (39,331) | −0.72% | 1983.3/1987.1 / 1984.4/1984.6 | not JIT-flat |
| blog `GET article.json` | no JIT (4.0.10) [exp-plain] | 4 | 2,930,366 → 2,929,709 | −0.02% (A/A 0.05%) | +0.00% (A/A 0.06%) | −58 (932) | −0.03% | 724.4 / 724.4 | flat |
| blog `GET article.json` | no JIT (4.0.10) [exp-tun] | 4 | 2,966,629 → 2,967,196 | +0.02% (A/A 0.10%) | +0.01% (A/A 0.01%) | −341 (932) | −0.03% | 724.4 / 724.4 | flat |
| blog `GET article.json` | ZJIT (4.0.10) [exp2-mmap-4] | 4 | 2,324,116 → 2,286,632 | **−1.61%** (A/A 0.60%) | **−0.07%** (A/A 0.03%) | 1,578 (1,566) | −0.07% | 724.4 / 724.4 | flat |
| blog `GET article.json` | ZJIT (4.0.10) [exp2-mxfast-4] | 4 | 2,271,747 → 2,270,901 | −0.04% (A/A 0.11%) | −0.02% (A/A 0.08%) | 547 (1,566) | −0.07% | 724.4 / 724.4 | flat |
| blog `GET article.json` | ZJIT (4.0.10) [exp2-plain-4] | 4 | 2,289,555 → 2,287,277 | **−0.10%** (A/A 0.05%) | **−0.09%** (A/A 0.02%) | 2,110 (1,566) | −0.07% | 724.4 / 724.4 | flat |
| blog `GET article.json` | ZJIT (master) [exp2-mmap-m] | 4 | 1,886,685 → 1,883,787 | −0.15% (A/A 14.98%) | −0.16% (A/A 0.16%) | 2,606 (1,558) | −0.08% | 728.55 / 729/728.9 | flat |
| blog `GET article.json` | ZJIT (master) [exp2-mxfast-m] | 4 | 1,687,151 → 1,685,568 | −0.09% (A/A 0.08%) | −0.10% (A/A 0.07%) | 1,670 (1,558) | −0.09% | 728.55/728.85 / 728.75/728.8 | flat |
| blog `GET article.json` | ZJIT (master) [exp2-plain-m] | 4 | 1,744,834 → 1,884,647 | +8.01% (A/A 14.75%) | +0.01% (A/A 0.16%) | −127 (1,558) | −0.09% | 728.75/728.7 / 728.75/728.9 | flat |
| blog `GET article.json` | ZJIT (master) [try] | 4 | 1,864,772 → 1,908,285 | +2.33% (A/A 17.87%) | −0.21% (A/A 0.19%) | 3,428 (1,558) | −0.08% | 728.55/728.6 / 728.8/728.55 | flat |
