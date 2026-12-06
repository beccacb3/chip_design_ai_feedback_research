### Requirement Group `[REQ_PIXEL_OUTPUT_BLANKING]`
Requirement: When the display is not in the visible region (vidon == 0), all RGB 
output channels are driven to 0 (black). This occurs during horizontal 
and vertical blanking periods.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_BLANKING.sv:85: FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not black during blanking period
       Time: 13010000 Scope: tb_REQ_PIXEL_OUTPUT_BLANKING.check_blanking_period
