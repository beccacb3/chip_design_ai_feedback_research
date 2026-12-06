### Requirement Group `[REQ_RESET]`
Requirement: When rst is asserted, the arbiter must deassert all grant signals, reset the mux selector to master 0, and enter the REQ_0 state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:56: FAIL: [REQ_RESET] Grant signals mismatch: gnt0=0, gnt1=0, gnt2=0
       Time: 45000 Scope: tb_REQ_RESET.check_grants
