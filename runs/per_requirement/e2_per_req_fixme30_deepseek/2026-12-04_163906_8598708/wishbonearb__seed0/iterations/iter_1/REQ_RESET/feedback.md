### Requirement Group `[REQ_RESET]`
Requirement: When rst is asserted, the arbiter must deassert all grant signals, reset the mux selector to master 0, and enter the REQ_0 state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:101: FAIL: [REQ_RESET] reset_active_with_master0_request - gnt0 not asserted after reset
       Time: 90000 Scope: tb_REQ_RESET.test_reset_with_master0
