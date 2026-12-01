| Shape | Ruby, mode | Logging | Request | main | shape | Change [95%] | A/A [95%] | Claim | JIT-flat |
| --- | --- | --- | --- | ---: | ---: | --- | --- | --- | --- |
| S | 4.0.10, YJIT | :fatal | GET /ok | 128.36 µs | 126.93 µs | −0.4% [−1.4%, +0.3%] | −0.5% [−1.4%, +0.1%] | no claim | no |
| S | 4.0.10, YJIT | :fatal | GET /items/42 | 133.19 µs | 131.70 µs | −0.6% [−1.8%, +0.5%] | −0.5% [−1.7%, +0.1%] | no claim | no |
| S | 4.0.10, YJIT | generated | GET /ok | 194.94 µs | 187.54 µs | −3.5% [−4.2%, −2.8%] | −0.7% [−1.6%, +0.2%] | no claim | no |
| S | 4.0.10, YJIT | generated | GET /items/42 | 205.62 µs | 198.04 µs | −3.2% [−4.1%, −2.5%] | −0.6% [−1.3%, +1.0%] | no claim | no |
