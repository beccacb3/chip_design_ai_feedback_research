### Requirement Group `[REQ_SHIFT_OPERATION]`
Requirement: When reset is inactive and Enable is asserted, the CRC state shifts with polynomial feedback. The specification calls this a right shift; the RTL transfers bits toward higher bit indices.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_SHIFT_OPERATION.sv:54: FAIL: [REQ_SHIFT_OPERATION] tb: MSB not set
       Time: 86000 Scope: tb_REQ_SHIFT_OPERATION
