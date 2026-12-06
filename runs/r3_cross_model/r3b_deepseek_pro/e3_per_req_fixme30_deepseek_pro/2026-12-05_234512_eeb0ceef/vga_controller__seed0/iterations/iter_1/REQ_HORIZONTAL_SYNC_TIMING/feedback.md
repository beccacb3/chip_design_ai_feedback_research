### Requirement Group `[REQ_HORIZONTAL_SYNC_TIMING]`
Requirement: During normal operation, the horizontal counter increments from 0 to 799.
VGA_HS is high during the visible region (hc < 640), front porch 
(640 <= hc < 656), and back porch (752 <= hc < 800). VGA_HS is low 
during the sync pulse (656 <= hc < 752). When hc reaches 799, it resets 
to 0 and vsenable is asserted to signal the end of a horizontal line.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_SYNC_TIMING.sv:51: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_SYNC_TIMING.sv:83: warning: task definition for "check_line_end_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_SYNC_TIMING.sv:155: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_SYNC_TIMING.sv:157: error: malformed statement
