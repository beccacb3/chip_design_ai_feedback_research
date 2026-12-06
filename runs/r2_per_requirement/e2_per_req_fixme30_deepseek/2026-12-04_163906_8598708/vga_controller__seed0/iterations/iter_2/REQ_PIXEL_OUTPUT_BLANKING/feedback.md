### Requirement Group `[REQ_PIXEL_OUTPUT_BLANKING]`
Requirement: When the display is not in the visible region (vidon == 0), all RGB 
output channels are driven to 0 (black). This occurs during horizontal 
and vertical blanking periods.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing horizontal blanking period...
Testing visible region with pattern...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_PIXEL_OUTPUT_BLANKING.sv:167: FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero in visible region at cycle 959, addr=0
       Time: 8419340000 Scope: tb_REQ_PIXEL_OUTPUT_BLANKING.$unm_blk_30
