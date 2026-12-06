### Requirement Group `[REQ_STATUS_REGISTER_UPDATE]`
Requirement: The status register r2 is updated on each clock edge. When reg_sr_clr is asserted, r2 is cleared to zero. Otherwise, the status flags (carry, zero, negative, overflow) are updated from alu_stat when the corresponding alu_stat_wr bits are set, or from the destination value when r2_wr is asserted, or retain their previous values. The upper bits [7:3] are updated from the destination value when r2_wr is asserted, otherwise retained.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:122: FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_1 failed
       Time: 50000 Scope: tb_REQ_STATUS_REGISTER_UPDATE.test_alu_flag_write
