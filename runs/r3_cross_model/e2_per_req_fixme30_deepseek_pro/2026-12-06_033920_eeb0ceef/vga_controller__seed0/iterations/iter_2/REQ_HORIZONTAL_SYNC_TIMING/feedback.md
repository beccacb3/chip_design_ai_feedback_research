### Requirement Group `[REQ_HORIZONTAL_SYNC_TIMING]`
Requirement: During normal operation, the horizontal counter increments from 0 to 799.
VGA_HS is high during the visible region (hc < 640), front porch 
(640 <= hc < 656), and back porch (752 <= hc < 800). VGA_HS is low 
during the sync pulse (656 <= hc < 752). When hc reaches 799, it resets 
to 0 and vsenable is asserted to signal the end of a horizontal line.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing visible region (hc 0..639)...
Testing front porch (hc 640..655)...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_HORIZONTAL_SYNC_TIMING.sv:86: FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS mismatch at hc=655. Expected 1, got 0
       Time: 26290000 Scope: tb_REQ_HORIZONTAL_SYNC_TIMING.advance_and_check
