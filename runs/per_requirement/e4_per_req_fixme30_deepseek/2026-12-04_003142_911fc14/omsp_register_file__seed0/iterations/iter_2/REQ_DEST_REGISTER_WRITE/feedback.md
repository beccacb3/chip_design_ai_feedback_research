### Requirement Group `[REQ_DEST_REGISTER_WRITE]`
Requirement: When reg_dest_wr is asserted and a destination register is selected via inst_dest, the selected register is written with the modified destination value reg_dest_val_in. For byte operations (inst_bw=1), the upper 8 bits are zeroed; for word operations, the full 16-bit value is written. The stack pointer r1 additionally masks bit 0 to zero.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:112: FAIL: [REQ_DEST_REGISTER_WRITE] r1_byte mismatch: expected 00cd, got 00cc
       Time: 316000 Scope: tb_REQ_DEST_REGISTER_WRITE.check_register
