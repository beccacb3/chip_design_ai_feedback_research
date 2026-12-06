### Requirement Group `[REQ_RESET]`
Requirement: On power-up clear (puc), all registers r1 through r15 are reset to zero, and the status register r2 is cleared to zero, clearing all status flags and control bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:120: FAIL: [REQ_RESET] Register r          1 is not zero after reset
       Time: 20000 Scope: tb_REQ_RESET.check_registers_zero
