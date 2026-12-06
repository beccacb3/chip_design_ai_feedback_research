### Requirement Group `[REQ_AUTO_PRECHARGE_WRITE]`
Requirement: When a write command with auto-precharge is issued, the bank is automatically precharged
after the write burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the write burst.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting write auto-precharge tests...
Testing write auto-precharge for Bank 0
Bank 0 successfully activated after auto-precharge
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:226: FAIL: [REQ_AUTO_PRECHARGE_WRITE] Read data mismatch on lower byte. Expected: aa, Actual: ad
       Time: 725000 Scope: tb_REQ_AUTO_PRECHARGE_WRITE.verify_read_data
