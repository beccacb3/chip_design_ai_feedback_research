### Requirement Group `[REQ_SHIFT_OPERATION]`
Requirement: When reset is inactive and Enable is asserted, the CRC state shifts with polynomial feedback. The specification calls this a right shift; the RTL transfers bits toward higher bit indices.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_SHIFT_OPERATION.sv:44: FAIL: [REQ_SHIFT_OPERATION] Setup state for test 1: Expected CRC = 0001000, Actual CRC = 0001001
       Time: 26000 Scope: tb_REQ_SHIFT_OPERATION.check_crc
