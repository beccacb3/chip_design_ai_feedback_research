### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_ENABLE_GATING.sv:50: FAIL: [REQ_ENABLE_GATING] disabled_with_bitval_zero - cycle 1: Expected CRC=0x00, Got CRC=0x09
       Time: 55000 Scope: tb_REQ_ENABLE_GATING.check_crc
