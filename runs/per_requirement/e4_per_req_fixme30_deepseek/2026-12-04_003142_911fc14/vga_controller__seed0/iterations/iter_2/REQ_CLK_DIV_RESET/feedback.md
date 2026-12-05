### Requirement Group `[REQ_CLK_DIV_RESET]`
Requirement: On reset (reset_n low), the 25 MHz divided clock (clk_25) is cleared to 0.
When reset is released, clk_25 toggles on every rising edge of clk_50,
producing a 25 MHz clock from the 50 MHz input.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_CLK_DIV_RESET] Testing reset active behavior
INFO: [REQ_CLK_DIV_RESET] Reset active - outputs stable
INFO: [REQ_CLK_DIV_RESET] Testing clock toggle after reset release
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_CLK_DIV_RESET.sv:120: FAIL: [REQ_CLK_DIV_RESET] read_addr not progressing - clk_25 not toggling
       Time: 16251000 Scope: tb_REQ_CLK_DIV_RESET.check_clock_toggle
