### Requirement Group `[REQ_AUTO_PRECHARGE_READ]`
Requirement: When a read command with auto-precharge is issued, the bank is automatically precharged
after the read burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the read burst.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        25 ns ERROR: all banks must be Precharge before Load Mode Register
at time        25 ns ERROR: tRC violation during Load Mode Register
at time        35 ns ERROR: Bank 0 is not Precharged.
at time        35 ns ERROR: tMRD violation during Activate bank = 0
at time        35 ns ERROR: tRC violation during Activate bank = 0
at time        75 ns ERROR: tWR violation during Precharge bank 0
at time       105 ns ERROR: tRP violation during Activate bank 0
at time       115 ns ERROR: tRCD violation during Read or Write to Bank 0
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_PRECHARGE_READ.sv:187: FAIL: [REQ_AUTO_PRECHARGE_READ] Bank 0 read data mismatch: expected a500, got zzzz
       Time: 136000 Scope: tb_REQ_AUTO_PRECHARGE_READ.$ivl_for_loop0
