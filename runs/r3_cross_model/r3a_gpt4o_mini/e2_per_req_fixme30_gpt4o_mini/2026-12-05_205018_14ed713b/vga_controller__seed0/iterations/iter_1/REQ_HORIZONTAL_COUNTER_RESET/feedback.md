### Requirement Group `[REQ_HORIZONTAL_COUNTER_RESET]`
Requirement: On reset (reset_n low), the horizontal counter (hc) is cleared to 0,
VGA_HS is deasserted (set to 1), and vsenable is cleared to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_COUNTER_RESET.sv:63: FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS should be 0 after reset
       Time: 130000 Scope: tb_REQ_HORIZONTAL_COUNTER_RESET
