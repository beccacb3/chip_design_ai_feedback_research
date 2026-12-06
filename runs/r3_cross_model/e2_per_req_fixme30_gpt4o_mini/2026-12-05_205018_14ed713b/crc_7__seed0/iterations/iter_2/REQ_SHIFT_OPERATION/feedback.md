### Requirement Group `[REQ_SHIFT_OPERATION]`
Requirement: When reset is inactive and Enable is asserted, the CRC state shifts with polynomial feedback. The specification calls this a right shift; the RTL transfers bits toward higher bit indices.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_SHIFT_OPERATION.sv:41: FAIL: [REQ_SHIFT_OPERATION] CRC mismatch. Expected: 0000001, Got: 0011011
       Time: 60000 Scope: tb_REQ_SHIFT_OPERATION.check_crc
