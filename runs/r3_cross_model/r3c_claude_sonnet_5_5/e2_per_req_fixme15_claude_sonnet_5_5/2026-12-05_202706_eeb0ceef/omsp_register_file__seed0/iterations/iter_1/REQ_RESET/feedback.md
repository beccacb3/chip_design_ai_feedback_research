### Requirement Group `[REQ_RESET]`
Requirement: On power-up clear (puc), all registers r1 through r15 are reset to zero, and the status register r2 is cleared to zero, clearing all status flags and control bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:40: FAIL: [REQ_RESET] control bits not zero
       Time: 2936000 Scope: tb_REQ_RESET.check_zero
