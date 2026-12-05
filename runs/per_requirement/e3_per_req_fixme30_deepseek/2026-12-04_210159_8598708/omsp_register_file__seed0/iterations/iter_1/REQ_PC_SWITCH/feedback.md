### Requirement Group `[REQ_PC_SWITCH]`
Requirement: The pc_sw output provides the modified destination value reg_dest_val_in for branch or call operations. The pc_sw_wr output is asserted when the destination register is r0 (PC) with a write, or when reg_pc_call is asserted for a CALL instruction.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_PC_SWITCH.sv:88: FAIL: [REQ_PC_SWITCH] no_pc_write: pc_sw mismatch. Expected 0, got 1111
       Time: 200000 Scope: tb_REQ_PC_SWITCH.check_pc_switch
