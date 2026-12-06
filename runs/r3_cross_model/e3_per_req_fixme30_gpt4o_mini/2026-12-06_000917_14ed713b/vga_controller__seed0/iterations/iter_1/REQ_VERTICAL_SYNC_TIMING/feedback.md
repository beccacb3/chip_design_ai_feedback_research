### Requirement Group `[REQ_VERTICAL_SYNC_TIMING]`
Requirement: During normal operation, the vertical counter increments when vsenable 
is high. VGA_VS is high during the visible region (vc < 480), front porch 
(480 <= vc < 491), and back porch (493 <= vc < 524). VGA_VS is low during 
the sync pulse (491 <= vc < 493). When vc reaches 523, it resets to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_VERTICAL_SYNC_TIMING.sv:90: FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during sync pulse (vc = 491)
       Time: 10050000 Scope: tb_REQ_VERTICAL_SYNC_TIMING.check_vertical_sync_timing
