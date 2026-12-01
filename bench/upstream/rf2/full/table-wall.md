| Shape | Ruby, mode | Logging | Request | main | shape | Change [95%] | A/A [95%] | Claim | JIT-flat |
| --- | --- | --- | --- | ---: | ---: | --- | --- | --- | --- |
| S | master 0d399335b7, ZJIT | :fatal | GET /ok | 123.94 µs | 123.75 µs | +0.4% [−0.9%, +0.9%] | −0.0% [−1.1%, +1.4%] | no claim | yes |
| S | master 0d399335b7, ZJIT | :fatal | GET /items/42 | 136.63 µs | 137.11 µs | +0.4% [−0.3%, +1.7%] | +0.2% [−1.5%, +1.8%] | no claim | yes |
| S | 4.0.10, YJIT | generated | GET /ok | 193.67 µs | 188.18 µs | −3.0% [−3.3%, −2.5%] | +0.4% [−0.3%, +1.0%] | no claim | no |
| S | 4.0.10, YJIT | generated | GET /items/42 | 204.68 µs | 199.97 µs | −2.5% [−3.1%, −1.8%] | +0.5% [−0.6%, +0.7%] | no claim | no |
| S | master 0d399335b7, ZJIT | generated | GET /ok | 192.62 µs | 186.12 µs | −3.6% [−4.4%, −2.5%] | −0.1% [−0.8%, +0.9%] | faster | yes |
| S | master 0d399335b7, ZJIT | generated | GET /items/42 | 214.53 µs | 207.83 µs | −2.9% [−3.8%, −1.7%] | −0.1% [−0.7%, +0.3%] | faster | yes |
