### Requirement Group `[REQ_PIXEL_OUTPUT_VISIBLE]`
Requirement: When the display is in the visible region (vidon == 1) and the current 
position is within the test pattern area (hc < 480 && vc < 400), the 
RGB outputs are driven from vid_data. The 12-bit vid_data is split into 
4-bit red, green, and blue channels.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:72: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:110: warning: task definition for "update_expected_state" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:473: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:473: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:526: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:526: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:591: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:591: error: malformed statement
