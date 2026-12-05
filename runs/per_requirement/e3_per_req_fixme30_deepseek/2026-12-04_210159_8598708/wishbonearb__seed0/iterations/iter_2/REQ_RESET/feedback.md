### Requirement Group `[REQ_RESET]`
Requirement: When rst is asserted, the arbiter must deassert all grant signals, reset the mux selector to master 0, and enter the REQ_0 state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:76: FAIL: [REQ_RESET] reset_active: Not in REQ_0 state after reset (master 0 not granted)
       Time: 105000 Scope: tb_REQ_RESET.check_reset_state
