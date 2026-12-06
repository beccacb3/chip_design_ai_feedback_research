### Requirement Group `[REQ_GRANT_MASTER1]`
Requirement: When in GNT_1 state, the arbiter asserts gnt1, selects master 1's inputs via muxSel, and holds the grant while req1 remains asserted. When req1 deasserts, the arbiter deasserts gnt1 and transitions to REQ_2.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: master1_granted_with_request
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER1.sv:98: FAIL: [REQ_GRANT_MASTER1] addr_o mismatch. Expected a1, got 00
       Time: 25000 Scope: tb_REQ_GRANT_MASTER1.check_outputs
