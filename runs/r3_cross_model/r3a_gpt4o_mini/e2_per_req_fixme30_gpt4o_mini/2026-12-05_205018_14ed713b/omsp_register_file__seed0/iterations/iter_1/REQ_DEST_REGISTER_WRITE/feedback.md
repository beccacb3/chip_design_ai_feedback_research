### Requirement Group `[REQ_DEST_REGISTER_WRITE]`
Requirement: When reg_dest_wr is asserted and a destination register is selected via inst_dest, the selected register is written with the modified destination value reg_dest_val_in. For byte operations (inst_bw=1), the upper 8 bits are zeroed; for word operations, the full 16-bit value is written. The stack pointer r1 additionally masks bit 0 to zero.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:114:  779175911216214865907422337765981416429699685419541853006479629955765117688367089136209230445211219339451785207991668272766141997170
       Time: 40000 Scope: tb_REQ_DEST_REGISTER_WRITE.test_register_write
