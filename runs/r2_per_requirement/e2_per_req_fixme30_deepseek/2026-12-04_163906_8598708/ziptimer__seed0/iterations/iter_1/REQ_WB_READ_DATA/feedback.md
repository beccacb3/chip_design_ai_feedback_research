### Requirement Group `[REQ_WB_READ_DATA]`
Requirement: Provides the current timer value and auto-reload status on the Wishbone read data bus.
The most significant bit of the read data reflects the auto-reload configuration, and
the lower bits reflect the current timer value. When the bit width is less than the
full bus width, zero padding is inserted between the auto-reload bit and the timer value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: [REQ_WB_READ_DATA] read_zero_timer
PASS: [REQ_WB_READ_DATA] read_nonzero_timer
PASS: [REQ_WB_READ_DATA] read_auto_reload_enabled
PASS: [REQ_WB_READ_DATA] read_auto_reload_disabled
PASS: [REQ_WB_READ_DATA] read_decremented_timer
PASS: [REQ_WB_READ_DATA] read_after_reload
PASS: [REQ_WB_READ_DATA] read_zero_after_write
PASS: [REQ_WB_READ_DATA] read_max_value
PASS: [REQ_WB_READ_DATA] read_max_value_auto_reload
PASS: [REQ_WB_READ_DATA] read_during_countdown
PASS: [REQ_WB_READ_DATA] read_during_countdown_auto_reload
PASS: [REQ_WB_READ_DATA] read_at_zero_no_reload
PASS: [REQ_WB_READ_DATA] read_after_reload_cycle
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_READ_DATA.sv:81: FAIL: [REQ_WB_READ_DATA] Read data mismatch. Expected 01, got 81
       Time: 750000 Scope: tb_REQ_WB_READ_DATA.check_read_data
