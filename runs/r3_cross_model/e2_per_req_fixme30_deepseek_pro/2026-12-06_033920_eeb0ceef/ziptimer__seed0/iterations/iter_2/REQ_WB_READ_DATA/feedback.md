### Requirement Group `[REQ_WB_READ_DATA]`
Requirement: Provides the current timer value and auto-reload status on the Wishbone read data bus.
The most significant bit of the read data reflects the auto-reload configuration, and
the lower bits reflect the current timer value. When the bit width is less than the
full bus width, zero padding is inserted between the auto-reload bit and the timer value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_READ_DATA.sv:96: FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: Expected 0x12345675, got 0x12345672
       Time: 190000 Scope: tb_REQ_WB_READ_DATA.check_read_data
