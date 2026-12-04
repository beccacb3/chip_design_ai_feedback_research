### Requirement Group `[REQ_PIXEL_OUTPUT_BLANKING]`
Requirement: When the display is not in the visible region (vidon == 0), all RGB 
output channels are driven to 0 (black). This occurs during horizontal 
and vertical blanking periods.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Waiting for frame synchronization...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_PIXEL_OUTPUT_BLANKING.sv:298: FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during blanking at time 12810000 (hc=640 vc=0)
       Time: 12810000 Scope: tb_REQ_PIXEL_OUTPUT_BLANKING
