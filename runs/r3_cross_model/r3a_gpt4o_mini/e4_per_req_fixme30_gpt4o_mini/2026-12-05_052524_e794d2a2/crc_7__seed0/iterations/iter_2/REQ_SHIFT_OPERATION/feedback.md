### Requirement Group `[REQ_SHIFT_OPERATION]`
Requirement: When reset is inactive and Enable is asserted, the CRC state shifts with polynomial feedback. The specification calls this a right shift; the RTL transfers bits toward higher bit indices.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_SHIFT_OPERATION.sv:49: FAIL: [REQ_SHIFT_OPERATION] Expected CRC: 0000001, Got: 0001001
       Time: 30000 Scope: tb_REQ_SHIFT_OPERATION.check_crc
