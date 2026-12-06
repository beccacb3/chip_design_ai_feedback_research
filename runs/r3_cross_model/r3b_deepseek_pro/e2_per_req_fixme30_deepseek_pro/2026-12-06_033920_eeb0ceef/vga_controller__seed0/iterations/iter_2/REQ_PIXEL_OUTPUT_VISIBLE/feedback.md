### Requirement Group `[REQ_PIXEL_OUTPUT_VISIBLE]`
Requirement: When the display is in the visible region (vidon == 1) and the current 
position is within the test pattern area (hc < 480 && vc < 400), the 
RGB outputs are driven from vid_data. The 12-bit vid_data is split into 
4-bit red, green, and blue channels.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:146: FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not zero after reset
       Time: 70000 Scope: tb_REQ_PIXEL_OUTPUT_VISIBLE.$unm_blk_36
