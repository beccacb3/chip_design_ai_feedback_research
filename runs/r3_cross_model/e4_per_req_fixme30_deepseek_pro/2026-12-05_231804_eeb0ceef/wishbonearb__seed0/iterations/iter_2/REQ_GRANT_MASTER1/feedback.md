### Requirement Group `[REQ_GRANT_MASTER1]`
Requirement: When in GNT_1 state, the arbiter asserts gnt1, selects master 1's inputs via muxSel, and holds the grant while req1 remains asserted. When req1 deasserts, the arbiter deasserts gnt1 and transitions to REQ_2.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: grant_acquisition
Running: master1_granted_with_request
Running: grant_retention_under_contention
Running: master1_granted_request_released
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_GRANT_MASTER1.sv:199: FAIL: [REQ_GRANT_MASTER1] After req1 deassert, gnt1 should be 0, got 1
       Time: 105000 Scope: tb_REQ_GRANT_MASTER1
