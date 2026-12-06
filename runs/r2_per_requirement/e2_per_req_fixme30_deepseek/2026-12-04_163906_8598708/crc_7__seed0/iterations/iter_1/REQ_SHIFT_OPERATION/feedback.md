### Requirement Group `[REQ_SHIFT_OPERATION]`
Requirement: When reset is inactive and Enable is asserted, the CRC state shifts with polynomial feedback. The specification calls this a right shift; the RTL transfers bits toward higher bit indices.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_SHIFT_OPERATION.sv:44: FAIL: [REQ_SHIFT_OPERATION] enabled_shift_with_bitval_one: Expected CRC = 1001000, got 0001001
       Time: 36000 Scope: tb_REQ_SHIFT_OPERATION.check_crc
