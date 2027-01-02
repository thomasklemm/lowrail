# SGM1: generated attribute methods after a concurrent reset

On Rails main `6a14d2b4bb`, a reader can return the value of another column after one thread resets a model while another
thread generates its attribute methods. **No fix is built.** With ordinary threads we only saw a reader of a dropped
column that still exists, never a wrong value. Ruby 4.1.0.

`slots.rb` drops the second of four columns and places the reset between the layout of the attributes and the generation
of their methods, 5 tries each (`runs/slots.txt`):

| | `c` | `d` | `b`, the dropped column |
| --- | --- | --- | --- |
| `7a0bdf9883`, the parent of `b5200ac8f2` | right | right | `NoMethodError` |
| `b5200ac8f2` in rails/rails 59530 | right | right | `nil` |
| main, SHR1 and SLD1 | the value of `d` | nothing | the value of `c` |

`user.attributes` is right everywhere. The script forces the order with a model that overrides `load_schema`.

With ordinary threads, the reader of a dropped column still existed in 106, 107 and 95 of 300 trials on main, in 108, 113
and 113 with SHR1, and in none on 8.1.4.1. That run is in [SHR1](../shr1/README.md).

## Cause

`reload_schema_from_cache` expires the attribute methods before it waits for the model's monitor, so the loading thread
can generate them again from the old columns. The layout of the values came later, in November 2026, and turned the stale
reader into a wrong value.

## Why it is held

`define_attribute_methods` takes `GeneratedAttributeMethods::LOCK` and then the monitor. Expiring the methods under the
monitor takes them in the other order, which can deadlock. A fix needs one order for both locks in every path. A wrong
value with ordinary threads, or a report from an app, would justify that.
