### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting disabled_with_bitval_zero test
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_ENABLE_GATING.sv:56: FAIL: [REQ_ENABLE_GATING] CRC changed when disabled. Expected 0000000, got 0010010
       Time: 55000 Scope: tb_REQ_ENABLE_GATING.drive_bit_disabled
