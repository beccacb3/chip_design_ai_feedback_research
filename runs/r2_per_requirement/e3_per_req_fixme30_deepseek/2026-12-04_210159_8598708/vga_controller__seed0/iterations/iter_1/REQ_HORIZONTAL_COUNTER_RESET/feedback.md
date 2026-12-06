### Requirement Group `[REQ_HORIZONTAL_COUNTER_RESET]`
Requirement: On reset (reset_n low), the horizontal counter (hc) is cleared to 0,
VGA_HS is deasserted (set to 1), and vsenable is cleared to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_COUNTER_RESET.sv:64: FAIL: [REQ_HORIZONTAL_COUNTER_RESET] RGB outputs not 0 after reset
       Time: 100000 Scope: tb_REQ_HORIZONTAL_COUNTER_RESET.check_reset_active
