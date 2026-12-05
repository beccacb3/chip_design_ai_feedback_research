### Requirement Group `[REQ_AUTO_PRECHARGE_READ]`
Requirement: When a read command with auto-precharge is issued, the bank is automatically precharged
after the read burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the read burst.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time       265 ns ERROR: tRC violation during Auto Refresh
at time       295 ns ERROR: tRC violation during Load Mode Register
at time       325 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_PRECHARGE_READ.sv:148: FAIL: [REQ_AUTO_PRECHARGE_READ] Data mismatch on bank 0: expected a5a5, got zzzz
       Time: 481000 Scope: tb_REQ_AUTO_PRECHARGE_READ.read_auto_precharge
