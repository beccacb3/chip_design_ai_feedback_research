### Requirement Group `[REQ_VISIBLE_REGION_DETECTION]`
Requirement: The vidon signal is asserted when the current position is within the 
visible display area (hc < 640 && vc < 480), and deasserted otherwise.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Visible region at (0,0)
Test 2: Visible region at (320,240)
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_VISIBLE_REGION_DETECTION.sv:80: FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for position hc=320, vc=240
       Time: 132031000 Scope: tb_REQ_VISIBLE_REGION_DETECTION.wait_for_position
