### Requirement Group `[REQ_PIXEL_OUTPUT_BLANKING]`
Requirement: When the display is not in the visible region (vidon == 0), all RGB 
output channels are driven to 0 (black). This occurs during horizontal 
and vertical blanking periods.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_PIXEL_OUTPUT_BLANKING.sv:91: FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB output not zero during horizontal blanking
       Time: 8400010000 Scope: tb_REQ_PIXEL_OUTPUT_BLANKING.check_blanking_period
