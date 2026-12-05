### Requirement Group `[REQ_HORIZONTAL_SYNC_TIMING]`
Requirement: During normal operation, the horizontal counter increments from 0 to 799.
VGA_HS is high during the visible region (hc < 640), front porch 
(640 <= hc < 656), and back porch (752 <= hc < 800). VGA_HS is low 
during the sync pulse (656 <= hc < 752). When hc reaches 799, it resets 
to 0 and vsenable is asserted to signal the end of a horizontal line.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_SYNC_TIMING.sv:188: FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc counter out of range: 800
       Time: 31991000 Scope: tb_REQ_HORIZONTAL_SYNC_TIMING
