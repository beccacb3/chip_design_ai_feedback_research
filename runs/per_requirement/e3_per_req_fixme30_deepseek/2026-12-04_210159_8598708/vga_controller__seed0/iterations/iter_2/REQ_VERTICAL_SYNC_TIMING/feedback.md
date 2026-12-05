### Requirement Group `[REQ_VERTICAL_SYNC_TIMING]`
Requirement: During normal operation, the vertical counter increments when vsenable 
is high. VGA_VS is high during the visible region (vc < 480), front porch 
(480 <= vc < 491), and back porch (493 <= vc < 524). VGA_VS is low during 
the sync pulse (491 <= vc < 493). When vc reaches 523, it resets to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_VERTICAL_SYNC_TIMING.sv:110: FAIL: [REQ_VERTICAL_SYNC_TIMING] visible_region: expected vc=1, got 0
       Time: 31071000 Scope: tb_REQ_VERTICAL_SYNC_TIMING.$ivl_for_loop0
