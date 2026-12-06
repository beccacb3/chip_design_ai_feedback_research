### Requirement Group `[REQ_DEST_REGISTER_WRITE]`
Requirement: When reg_dest_wr is asserted and a destination register is selected via inst_dest, the selected register is written with the modified destination value reg_dest_val_in. For byte operations (inst_bw=1), the upper 8 bits are zeroed; for word operations, the full 16-bit value is written. The stack pointer r1 additionally masks bit 0 to zero.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing word writes to R1-R15...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:214: FAIL: [REQ_DEST_REGISTER_WRITE] word_write_r1: Register r0 unexpectedly changed. Expected 0000, got a5a5
       Time: 50000 Scope: tb_REQ_DEST_REGISTER_WRITE.check_other_regs_unchanged
