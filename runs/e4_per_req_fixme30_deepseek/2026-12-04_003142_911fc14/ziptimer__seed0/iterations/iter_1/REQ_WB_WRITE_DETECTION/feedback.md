### Requirement Group `[REQ_WB_WRITE_DETECTION]`
Requirement: Detects a Wishbone write operation when cycle, strobe, and write-enable are all asserted.
This write indication gates all configuration updates and timer value loads.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_WRITE_DETECTION.sv:96: FAIL: [REQ_WB_WRITE_DETECTION] Write with all signals asserted not detected - read data = 80000003, expected 80000005
       Time: 80000 Scope: tb_REQ_WB_WRITE_DETECTION.check_wb_write_asserted
