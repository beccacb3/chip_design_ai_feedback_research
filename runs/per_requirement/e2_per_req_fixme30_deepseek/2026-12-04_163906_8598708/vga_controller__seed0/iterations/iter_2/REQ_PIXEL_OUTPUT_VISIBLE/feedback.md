### Requirement Group `[REQ_PIXEL_OUTPUT_VISIBLE]`
Requirement: When the display is in the visible region (vidon == 1) and the current 
position is within the test pattern area (hc < 480 && vc < 400), the 
RGB outputs are driven from vid_data. The 12-bit vid_data is split into 
4-bit red, green, and blue channels.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_PIXEL_OUTPUT_VISIBLE.sv:214: FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Monitor detected RGB mismatch at hc=0, vc=0: expected R=0 G=0 B=0, got R=x G=x B=x
       Time: 110000 Scope: tb_REQ_PIXEL_OUTPUT_VISIBLE
