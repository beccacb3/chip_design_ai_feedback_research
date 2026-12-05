### Requirement Group `[REQ_GRAY_BIT_MANAGEMENT]`
Requirement: The gray bit (gb) is used to distinguish between full and empty states
when the write and read pointers are equal. It must be cleared to 0 on a
read operation (which can make the FIFO empty). The gray bit is also
cleared on reset and clear operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:93: FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read: FIFO should not be empty or full after read.
       Time: 90000 Scope: tb_REQ_GRAY_BIT_MANAGEMENT
