### Requirement Group `[REQ_DEST_REGISTER_WRITE]`
Requirement: When reg_dest_wr is asserted and a destination register is selected via inst_dest, the selected register is written with the modified destination value reg_dest_val_in. For byte operations (inst_bw=1), the upper 8 bits are zeroed; for word operations, the full 16-bit value is written. The stack pointer r1 additionally masks bit 0 to zero.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:109: FAIL: [REQ_DEST_REGISTER_WRITE] test 1: expected 1234, got 0000
       Time: 50000 Scope: tb_REQ_DEST_REGISTER_WRITE.write_register
