### Requirement Group `[REQ_PIXEL_OUTPUT_VISIBLE]`
Requirement: When the display is in the visible region (vidon == 1) and the current 
position is within the test pattern area (hc < 480 && vc < 400), the 
RGB outputs are driven from vid_data. The 12-bit vid_data is split into 
4-bit red, green, and blue channels.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:53: FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_R mismatch at hc=0, vc=0: expected 0, got 10
       Time: 155000 Scope: tb_REQ_PIXEL_OUTPUT_VISIBLE.check_rgb_outputs
