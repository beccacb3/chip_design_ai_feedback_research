### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:33: FAIL: [REQ_ENABLE_GATING] CRC changed while disabled, bit=0
       Time: 500000 Scope: tb_REQ_ENABLE_GATING.hold_check
