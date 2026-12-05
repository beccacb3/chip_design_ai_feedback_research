### Requirement Group `[REQ_CLK_DIV_RESET]`
Requirement: On reset (reset_n low), the 25 MHz divided clock (clk_25) is cleared to 0.
When reset is released, clk_25 toggles on every rising edge of clk_50,
producing a 25 MHz clock from the 50 MHz input.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reset_active scenario...
Testing clock_toggle scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_CLK_DIV_RESET.sv:122: FAIL: [REQ_CLK_DIV_RESET] read_addr not changing after reset release - clk_25 not toggling
       Time: 931000 Scope: tb_REQ_CLK_DIV_RESET.check_clock_toggle
