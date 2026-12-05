### Requirement Group `[REQ_RESET]`
Requirement: On power-up clear (puc), all registers r1 through r15 are reset to zero, and the status register r2 is cleared to zero, clearing all status flags and control bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:173: FAIL: [REQ_RESET] puc_with_dest_write - pre-reset write check R2
       Time: 110000 Scope: tb_REQ_RESET
