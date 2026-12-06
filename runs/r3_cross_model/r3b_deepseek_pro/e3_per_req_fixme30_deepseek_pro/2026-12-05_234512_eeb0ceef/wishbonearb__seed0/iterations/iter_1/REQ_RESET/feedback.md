### Requirement Group `[REQ_RESET]`
Requirement: When rst is asserted, the arbiter must deassert all grant signals, reset the mux selector to master 0, and enter the REQ_0 state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: reset_active
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:102: FAIL: [REQ_RESET] Precondition: gnt1 not asserted before reset test
       Time: 20000 Scope: tb_REQ_RESET
