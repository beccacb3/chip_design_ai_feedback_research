### Requirement Group `[REQ_CLK_DIV_RESET]`
Requirement: On reset (reset_n low), the 25 MHz divided clock (clk_25) is cleared to 0.
When reset is released, clk_25 toggles on every rising edge of clk_50,
producing a 25 MHz clock from the 50 MHz input.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_CLK_DIV_RESET.sv:72: FAIL: [REQ_CLK_DIV_RESET] clk_25 did not toggle correctly.
       Time: 10000 Scope: tb_REQ_CLK_DIV_RESET.check_clk_25
