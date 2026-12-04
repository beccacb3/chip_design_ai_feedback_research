### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:43: FAIL: [REQ_ENABLE_GATING] After enabled cycle: Expected CRC = 1001000, Actual CRC = 0001001
       Time: 30000 Scope: tb_REQ_ENABLE_GATING.check_crc
