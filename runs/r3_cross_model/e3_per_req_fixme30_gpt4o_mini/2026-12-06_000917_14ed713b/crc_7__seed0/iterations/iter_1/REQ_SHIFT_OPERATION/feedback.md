### Requirement Group `[REQ_SHIFT_OPERATION]`
Requirement: When reset is inactive and Enable is asserted, the CRC state shifts with polynomial feedback. The specification calls this a right shift; the RTL transfers bits toward higher bit indices.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_SHIFT_OPERATION.sv:51: FAIL: [REQ_SHIFT_OPERATION] Expected CRC: 0000001, Got: 0001001
       Time: 40000 Scope: tb_REQ_SHIFT_OPERATION.check_crc
