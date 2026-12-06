### Requirement Group `[REQ_GRAY_BIT_MANAGEMENT]`
Requirement: The gray bit (gb) is used to distinguish between full and empty states
when the write and read pointers are equal. It must be cleared to 0 on a
read operation (which can make the FIFO empty). The gray bit is also
cleared on reset and clear operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: gray_bit_cleared_on_read
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:106: FAIL: [REQ_GRAY_BIT_MANAGEMENT] Read data mismatch. Expected 11, got 22
       Time: 150000 Scope: tb_REQ_GRAY_BIT_MANAGEMENT.test_gray_bit_cleared_on_read
