### Requirement Group `[REQ_PIXEL_OUTPUT_BLANKING]`
Requirement: When the display is not in the visible region (vidon == 0), all RGB 
output channels are driven to 0 (black). This occurs during horizontal 
and vertical blanking periods.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_PIXEL_OUTPUT_BLANKING.sv:61: FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero during visible region at cycle 959
       Time: 19231000 Scope: tb_REQ_PIXEL_OUTPUT_BLANKING.check_visible_rgb
