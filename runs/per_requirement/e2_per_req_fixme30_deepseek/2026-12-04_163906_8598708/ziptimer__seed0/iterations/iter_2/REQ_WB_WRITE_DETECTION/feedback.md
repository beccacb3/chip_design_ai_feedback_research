### Requirement Group `[REQ_WB_WRITE_DETECTION]`
Requirement: Detects a Wishbone write operation when cycle, strobe, and write-enable are all asserted.
This write indication gates all configuration updates and timer value loads.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing wb_write_asserted scenario...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_WRITE_DETECTION.sv:145: FAIL: [REQ_WB_WRITE_DETECTION] Timer value not loaded after write with all signals asserted
       Time: 66000 Scope: tb_REQ_WB_WRITE_DETECTION.test_wb_write_asserted
