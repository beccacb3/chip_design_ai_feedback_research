### Requirement Group `[REQ_WB_WRITE_DETECTION]`
Requirement: Detects a Wishbone write operation when cycle, strobe, and write-enable are all asserted.
This write indication gates all configuration updates and timer value loads.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: wb_write_asserted - checking write detection with all signals asserted
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_WRITE_DETECTION.sv:100: FAIL: [REQ_WB_WRITE_DETECTION] Write value 0x12345678 not reflected in readback (got 0x12345675)
       Time: 90000 Scope: tb_REQ_WB_WRITE_DETECTION.check_write_updates_value
