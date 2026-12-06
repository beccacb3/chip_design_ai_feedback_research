### Requirement Group `[REQ_WB_READ_DATA]`
Requirement: Provides the current timer value and auto-reload status on the Wishbone read data bus.
The most significant bit of the read data reflects the auto-reload configuration, and
the lower bits reflect the current timer value. When the bit width is less than the
full bus width, zero padding is inserted between the auto-reload bit and the timer value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_READ_DATA.sv:146: FAIL: [REQ_WB_READ_DATA] Expected timer value with auto-reload enabled, got 40001
       Time: 160000 Scope: tb_REQ_WB_READ_DATA.test_read_auto_reload_enabled
