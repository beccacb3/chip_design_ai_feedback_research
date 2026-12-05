### Requirement Group `[REQ_AUTO_PRECHARGE_WRITE]`
Requirement: When a write command with auto-precharge is issued, the bank is automatically precharged
after the write burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the write burst.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        25 ns ERROR: all banks must be Precharge before Load Mode Register
at time        25 ns ERROR: tRC violation during Load Mode Register
at time        55 ns ERROR: Bank 0 is not Precharged.
at time        55 ns ERROR: tRC violation during Activate bank = 0
at time       175 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:132: FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 0 data mismatch after auto-precharge write. Expected a5a5, got zzzz
       Time: 231000 Scope: tb_REQ_AUTO_PRECHARGE_WRITE.check_auto_precharge
