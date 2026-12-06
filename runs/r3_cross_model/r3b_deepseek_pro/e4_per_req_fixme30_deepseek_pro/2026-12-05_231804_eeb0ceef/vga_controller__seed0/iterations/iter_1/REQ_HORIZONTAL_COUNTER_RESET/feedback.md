### Requirement Group `[REQ_HORIZONTAL_COUNTER_RESET]`
Requirement: On reset (reset_n low), the horizontal counter (hc) is cleared to 0,
VGA_HS is deasserted (set to 1), and vsenable is cleared to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_COUNTER_RESET.sv:83: FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr did not increment from 0 after reset release. Expected 1, got    0
       Time: 220000 Scope: tb_REQ_HORIZONTAL_COUNTER_RESET.apply_reset_and_check
