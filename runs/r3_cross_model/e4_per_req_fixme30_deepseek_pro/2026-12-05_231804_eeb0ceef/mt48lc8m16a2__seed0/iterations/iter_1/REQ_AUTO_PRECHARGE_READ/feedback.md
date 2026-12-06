### Requirement Group `[REQ_AUTO_PRECHARGE_READ]`
Requirement: When a read command with auto-precharge is issued, the bank is automatically precharged
after the read burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the read burst.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_AUTO_PRECHARGE_READ tests...
at time      2035 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2215 ns ERROR: all banks must be Precharge before Load Mode Register
Testing auto-precharge read request for Bank 0...
at time      2325 ns ERROR: tWR violation during Precharge bank 0
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_READ.sv:238: FAIL: [REQ_AUTO_PRECHARGE_READ] Bank 0 read data mismatch. Expected: 1555, Got: zzzz
       Time: 2410000 Scope: tb_REQ_AUTO_PRECHARGE_READ.test_auto_precharge_read_bank
