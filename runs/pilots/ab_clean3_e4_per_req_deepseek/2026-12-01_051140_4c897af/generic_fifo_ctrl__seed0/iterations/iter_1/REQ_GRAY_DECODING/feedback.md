### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_gray_zero...
Testing write_gray_nonzero...
Testing read_gray_zero...
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_DECODING.sv:142: FAIL: [REQ_GRAY_DECODING] read_gray_zero - FIFO should be empty when read pointer is 0
       Time: 357000 Scope: tb_REQ_GRAY_DECODING.check_read_gray_decoding
