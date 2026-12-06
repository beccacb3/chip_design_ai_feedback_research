### Requirement Group `[REQ_RESET]`
Requirement: When rst is asserted, the arbiter must deassert all grant signals, reset the mux selector to master 0, and enter the REQ_0 state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:76: FAIL: [REQ_RESET] Master 0 should be granted access after reset
       Time: 25000 Scope: tb_REQ_RESET
