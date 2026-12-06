### Requirement Group `[REQ_GRANT_MASTER2]`
Requirement: When in GNT_2 state, the arbiter asserts gnt2, selects master 2's inputs via muxSel, and holds the grant while req2 remains asserted. When req2 deasserts, the arbiter deasserts gnt2 and transitions to REQ_0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: master2_granted_with_request
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER2.sv:81: FAIL: [REQ_GRANT_MASTER2] gnt2 not asserted when req2 is active
       Time: 25000 Scope: tb_REQ_GRANT_MASTER2.check_master2_granted
