### Requirement Group `[REQ_VERTICAL_COUNTER_RESET]`
Requirement: On reset (reset_n low), the vertical counter (vc) is cleared to 0 and 
VGA_VS is deasserted (set to 1).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_VERTICAL_COUNTER_RESET.sv:76: FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not active (0) when vc=0 after reset. Got 1
       Time: 20110000 Scope: tb_REQ_VERTICAL_COUNTER_RESET
