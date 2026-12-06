### Requirement Group `[REQ_HORIZONTAL_COUNTER_RESET]`
Requirement: On reset (reset_n low), the horizontal counter (hc) is cleared to 0,
VGA_HS is deasserted (set to 1), and vsenable is cleared to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_HORIZONTAL_COUNTER_RESET.sv:96: FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Timeout waiting for VGA_HS falling edge after reset release
       Time: 16190000 Scope: tb_REQ_HORIZONTAL_COUNTER_RESET.apply_reset_and_check
