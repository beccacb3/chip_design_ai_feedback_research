### Requirement Group `[REQ_PC_SWITCH]`
Requirement: The pc_sw output provides the modified destination value reg_dest_val_in for branch or call operations. The pc_sw_wr output is asserted when the destination register is r0 (PC) with a write, or when reg_pc_call is asserted for a CALL instruction.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_PC_SWITCH.sv:103: FAIL: [REQ_PC_SWITCH] non_pc_write: pc_sw mismatch. Expected 0x0000, got 0xcafe
       Time: 185000 Scope: tb_REQ_PC_SWITCH.check_pc_switch
