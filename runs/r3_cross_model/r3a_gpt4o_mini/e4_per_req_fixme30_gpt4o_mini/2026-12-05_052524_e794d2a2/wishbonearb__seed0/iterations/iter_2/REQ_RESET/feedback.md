### Requirement Group `[REQ_RESET]`
Requirement: When rst is asserted, the arbiter must deassert all grant signals, reset the mux selector to master 0, and enter the REQ_0 state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:94: FAIL: [REQ_RESET] gnt0 should be 1 when req0 is asserted after reset
       Time: 70000 Scope: tb_REQ_RESET.reset_active_with_master0_request
