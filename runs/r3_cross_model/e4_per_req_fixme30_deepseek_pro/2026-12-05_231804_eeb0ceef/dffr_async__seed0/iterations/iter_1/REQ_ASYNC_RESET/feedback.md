### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: Active-high asynchronous reset (rst=1) immediately clears q and so to 0.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_ASYNC_RESET tests...
  Testing reset_clock_low...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/dffr_async__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:37: FAIL: [REQ_ASYNC_RESET] reset_clock_low - after reset deassertion, before clock edge: q mismatch. Expected 0, got f
       Time: 47000 Scope: tb_REQ_ASYNC_RESET.check_outputs
