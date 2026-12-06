### Requirement Group `[REQ_RESET]`
Requirement: When rst is asserted, the arbiter must deassert all grant signals, reset the mux selector to master 0, and enter the REQ_0 state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: reset_active
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:99: FAIL: [REQ_RESET] Precondition: gnt1 not asserted
       Time: 75000 Scope: tb_REQ_RESET.obtain_grant
