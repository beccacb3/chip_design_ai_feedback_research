### Requirement Group `[REQ_AUTO_PRECHARGE_READ]`
Requirement: When a read command with auto-precharge is issued, the bank is automatically precharged
after the read burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the read burst.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_AUTO_PRECHARGE_READ] Starting testbench
at time      2035 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2215 ns ERROR: all banks must be Precharge before Load Mode Register
INFO: [REQ_AUTO_PRECHARGE_READ] Testing auto-precharge read for Bank 0
at time      2385 ns ERROR: Bank 0 is not Precharged.
at time      2505 ns ERROR: tWR violation during Precharge bank 0
at time      2535 ns ERROR: tRP violation during Activate bank 0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_PRECHARGE_READ.sv:313: FAIL: [REQ_AUTO_PRECHARGE_READ] Bank 0: Verification read mismatch at index 0. Expected 0xa500, got 0xzzzz
       Time: 2590000 Scope: tb_REQ_AUTO_PRECHARGE_READ.verify_bank_precharged
