### Requirement Group `[REQ_CLK_DIV_RESET]`
Requirement: On reset (reset_n low), the 25 MHz divided clock (clk_25) is cleared to 0.
When reset is released, clk_25 toggles on every rising edge of clk_50,
producing a 25 MHz clock from the 50 MHz input.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reset_active scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_CLK_DIV_RESET.sv:75: FAIL: [REQ_CLK_DIV_RESET] VGA_HS not cleared after reset
       Time: 91000 Scope: tb_REQ_CLK_DIV_RESET.check_reset_active
