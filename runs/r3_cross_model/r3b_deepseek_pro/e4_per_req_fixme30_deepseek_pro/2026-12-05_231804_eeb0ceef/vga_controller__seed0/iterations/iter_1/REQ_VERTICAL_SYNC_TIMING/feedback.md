### Requirement Group `[REQ_VERTICAL_SYNC_TIMING]`
Requirement: During normal operation, the vertical counter increments when vsenable 
is high. VGA_VS is high during the visible region (vc < 480), front porch 
(480 <= vc < 491), and back porch (493 <= vc < 524). VGA_VS is low during 
the sync pulse (491 <= vc < 493). When vc reaches 523, it resets to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting VGA_VS timing verification...
Frame start detected at model_vc = 0
Testing visible region (vc 0 to 479)...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_VERTICAL_SYNC_TIMING.sv:165: FAIL: [REQ_VERTICAL_SYNC_TIMING] Model vc mismatch: expected 1, got 0
       Time: 4230000 Scope: tb_REQ_VERTICAL_SYNC_TIMING
