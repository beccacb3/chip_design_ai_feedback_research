### Requirement Group `[REQ_AUTO_PRECHARGE_WRITE]`
Requirement: When a write command with auto-precharge is issued, the bank is automatically precharged
after the write burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the write burst.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_auto_precharge_request_bank0
at time       165 ns ERROR: tRP violation during Auto Refresh
at time       185 ns ERROR: tRC violation during Auto Refresh
at time       205 ns ERROR: tRC violation during Load Mode Register
at time       225 ns ERROR: tRC violation during Activate bank = 0
at time       235 ns ERROR: Bank 0 is not Precharged.
at time       235 ns ERROR: tRC violation during Activate bank = 0
at time       245 ns ERROR: Bank 0 is not Precharged.
at time       245 ns ERROR: tRC violation during Activate bank = 0
at time       325 ns ERROR: Bank 0 is not Precharged.
at time       335 ns ERROR: Bank 0 is not Precharged.
at time       345 ns ERROR: Bank 0 is not Precharged.
at time       415 ns ERROR: tRP violation during Activate bank 0
at time       425 ns ERROR: Bank 0 is not Precharged.
at time       435 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:204: FAIL: [REQ_AUTO_PRECHARGE_WRITE] write_auto_precharge_request_bank0 - Data mismatch after auto-precharge write. Expected a5a5, got zzzz
       Time: 466000 Scope: tb_REQ_AUTO_PRECHARGE_WRITE.test_bank_auto_precharge
