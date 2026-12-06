### Requirement Group `[REQ_GRAY_BIT_MANAGEMENT]`
Requirement: The gray bit (gb) is used to distinguish between full and empty states
when the write and read pointers are equal. It must be cleared to 0 on a
read operation (which can make the FIFO empty). The gray bit is also
cleared on reset and clear operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:79: FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before reset check
       Time: 105000 Scope: tb_REQ_GRAY_BIT_MANAGEMENT.check_gray_bit_cleared_on_reset
