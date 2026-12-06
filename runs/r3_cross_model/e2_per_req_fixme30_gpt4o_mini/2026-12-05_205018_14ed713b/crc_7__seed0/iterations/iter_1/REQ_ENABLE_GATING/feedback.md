### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:51: FAIL: [REQ_ENABLE_GATING] Expected CRC: 0000001, Got: 0001001
       Time: 70000 Scope: tb_REQ_ENABLE_GATING.check_crc
