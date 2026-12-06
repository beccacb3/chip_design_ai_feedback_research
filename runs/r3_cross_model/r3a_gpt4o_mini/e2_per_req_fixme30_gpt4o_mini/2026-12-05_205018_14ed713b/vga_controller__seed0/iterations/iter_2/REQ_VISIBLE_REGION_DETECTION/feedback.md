### Requirement Group `[REQ_VISIBLE_REGION_DETECTION]`
Requirement: The vidon signal is asserted when the current position is within the 
visible display area (hc < 640 && vc < 480), and deasserted otherwise.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_VISIBLE_REGION_DETECTION.sv:85: FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be deasserted in non-visible region (hc: 640, vc: 0)
       Time: 13040000 Scope: tb_REQ_VISIBLE_REGION_DETECTION.test_visible_region
