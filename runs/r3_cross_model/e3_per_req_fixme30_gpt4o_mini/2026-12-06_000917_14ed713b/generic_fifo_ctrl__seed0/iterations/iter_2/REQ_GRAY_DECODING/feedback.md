### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_GRAY_DECODING.sv:93: FAIL: [REQ_GRAY_DECODING] Expected mem_waddr to be 0 for first write.
       Time: 45000 Scope: tb_REQ_GRAY_DECODING.test_write_gray_zero
