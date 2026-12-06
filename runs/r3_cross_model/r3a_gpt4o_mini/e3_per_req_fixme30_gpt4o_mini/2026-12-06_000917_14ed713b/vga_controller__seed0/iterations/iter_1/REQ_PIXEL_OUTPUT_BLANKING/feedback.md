### Requirement Group `[REQ_PIXEL_OUTPUT_BLANKING]`
Requirement: When the display is not in the visible region (vidon == 0), all RGB 
output channels are driven to 0 (black). This occurs during horizontal 
and vertical blanking periods.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_PIXEL_OUTPUT_BLANKING.sv:89: FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB output not zero during blanking period
       Time: 220000 Scope: tb_REQ_PIXEL_OUTPUT_BLANKING.test_blanking_period
