### Requirement Group `[REQ_HORIZONTAL_SYNC_TIMING]`
Requirement: During normal operation, the horizontal counter increments from 0 to 799.
VGA_HS is high during the visible region (hc < 640), front porch 
(640 <= hc < 656), and back porch (752 <= hc < 800). VGA_HS is low 
during the sync pulse (656 <= hc < 752). When hc reaches 799, it resets 
to 0 and vsenable is asserted to signal the end of a horizontal line.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_HORIZONTAL_SYNC_TIMING.sv:83: FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during visible region and front porch
       Time: 26310000 Scope: tb_REQ_HORIZONTAL_SYNC_TIMING.check_horizontal_sync_timing
