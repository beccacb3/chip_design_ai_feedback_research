### Requirement Group `[REQ_RESET]`
Requirement: On power-up clear (puc), all registers r1 through r15 are reset to zero, and the status register r2 is cleared to zero, clearing all status flags and control bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
--- Scenario: puc_asserted ---
PASS: puc_asserted
--- Scenario: puc_with_dest_write ---
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:122: FAIL: [REQ_RESET] r1 after puc+dest_write expected 0x0000, got 0xbeee
       Time: 470000 Scope: tb_REQ_RESET.check_register
