### Requirement Group `[REQ_PIXEL_OUTPUT_VISIBLE]`
Requirement: When the display is in the visible region (vidon == 1) and the current 
position is within the test pattern area (hc < 480 && vc < 400), the 
RGB outputs are driven from vid_data. The 12-bit vid_data is split into 
4-bit red, green, and blue channels.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:170: error: Cannot "return" from tasks.
1 error(s) during elaboration.
