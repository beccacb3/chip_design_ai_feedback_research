### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_ENABLE_GATING.sv:41: FAIL: [REQ_ENABLE_GATING] disabled_with_bitval_zero: Expected CRC=0001001, got 0011011
       Time: 70000 Scope: tb_REQ_ENABLE_GATING.check_crc
