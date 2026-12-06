### Requirement Group `[REQ_INDEPENDENT_OPERATION]`
Requirement: Support independent read and write operations across the two clock domains while respecting the full and empty conditions.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_INDEPENDENT_OPERATION testbench
==============================================
Starting write_only test...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:170: FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal mismatch. Expected: 1, Got: 0, count=0
       Time: 47000 Scope: tb_REQ_INDEPENDENT_OPERATION.check_status
