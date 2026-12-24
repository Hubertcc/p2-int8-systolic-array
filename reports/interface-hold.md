# Out-of-context interface hold analysis

The initial run routed both configurations with a 10 ns constraint. The core interface used input max/min delays of +1.0/+0.2 ns and output max/min delays of +1.0/−0.2 ns.

| Array | Routed WNS | Routed WHS | Worst hold paths |
| --- | ---: | ---: | --- |
| 4×4 | +5.421 ns | −0.102 ns | `busy`, `done` |
| 8×8 | +4.654 ns | −0.102 ns | `busy`, `done` |

Vivado warned that without an external clock buffer location it could not estimate global clock delay and skew for this out-of-context (OOC) interface. For the 4×4 `busy` path, the register drives the core boundary directly. The report lists a fast-corner C-to-Q delay of 0.084 ns, a data route of 0 ns to the boundary, and a 0.014 ns clock arrival at the register. Against the 0.200 ns minimum output budget, the hold slack is 0.084 + 0.014 − 0.200 = −0.102 ns.

The second run set `HD.CLK_SRC` to a legal K26 BUFGCE site and kept the same 10 ns and I/O timing budgets. That site models a future top-level design. Integration requires a new check with the actual clock network and endpoints.

In the second run, 4×4 and 8×8 WNS were +3.994 ns and +3.346 ns, and WHS were −1.411 ns and −1.687 ns. The worst hold paths moved to a B input and the boundary skew register. In the 4×4 case, Vivado estimated clock arrival at the register at 1.528 ns. External data, still referenced to an ideal boundary clock, arrived after 0.200 ns plus 0.019 ns of route delay. The synchronous harness subsequently timed the actual launch and capture registers from the same BUFG.

[Initial 4×4 timing](initial-4x4/routed_timing.rpt) · [Initial 8×8 timing](initial-8x8/routed_timing.rpt)

See [AMD UG905 on OOC clock-source constraints](https://docs.amd.com/api/khub/documents/6AuxHARoy_bn8JC57bYlDwQ/content#page=16).
