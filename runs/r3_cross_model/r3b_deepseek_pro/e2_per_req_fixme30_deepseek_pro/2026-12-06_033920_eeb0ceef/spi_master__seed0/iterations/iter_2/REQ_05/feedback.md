### Requirement Group `[REQ_05]`
Requirement: When the module is idle and the input buffer contains data, the module transitions to busy, asserts slave select, captures the prescaler, bit order, mode, and loads the input buffer into the shift register, also setting the first MOSI bit based on mode and bit order.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_05.sv:194: FAIL: [REQ_05] mode_0_msb_first: After write, buffempty expected 0, got 1
       Time: 45000 Scope: tb_REQ_05.$unm_blk_28
