### Requirement Group `[REQ_STATUS_REGISTER_UPDATE]`
Requirement: The status register r2 is updated on each clock edge. When reg_sr_clr is asserted, r2 is cleared to zero. Otherwise, the status flags (carry, zero, negative, overflow) are updated from alu_stat when the corresponding alu_stat_wr bits are set, or from the destination value when r2_wr is asserted, or retain their previous values. The upper bits [7:3] are updated from the destination value when r2_wr is asserted, otherwise retained.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:93: FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_write_update - status mismatch. Expected 1111, got 0111
       Time: 80000 Scope: tb_REQ_STATUS_REGISTER_UPDATE.check_status
