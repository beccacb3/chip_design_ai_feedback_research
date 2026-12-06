### Requirement Group `[REQ_WB_WRITE_DETECTION]`
Requirement: Detects a Wishbone write operation when cycle, strobe, and write-enable are all asserted.
This write indication gates all configuration updates and timer value loads.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_WRITE_DETECTION.sv:118: FAIL: [REQ_WB_WRITE_DETECTION] Write detection failed: expected 0xdeadbeef, got 0xdeadbeec
       Time: 80000 Scope: tb_REQ_WB_WRITE_DETECTION.$unm_blk_4
