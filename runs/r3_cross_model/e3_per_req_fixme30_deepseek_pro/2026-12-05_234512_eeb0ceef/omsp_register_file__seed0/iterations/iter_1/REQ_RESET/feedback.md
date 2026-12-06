### Requirement Group `[REQ_RESET]`
Requirement: On power-up clear (puc), all registers r1 through r15 are reset to zero, and the status register r2 is cleared to zero, clearing all status flags and control bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running scenario: puc_asserted
Running scenario: puc_with_dest_write
Running scenario: puc_with_sr_write
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:318: FAIL: [REQ_RESET] Register r2 not zero after puc with concurrent sr write. Expected 16'h0000, got 16'h0107
       Time: 540000 Scope: tb_REQ_RESET.$ivl_for_loop2
