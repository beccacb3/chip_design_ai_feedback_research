### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_GRAY_DECODING.sv:53: FAIL: [REQ_GRAY_DECODING] walmost_full set at level 2
       Time: 812000 Scope: tb_REQ_GRAY_DECODING.check
