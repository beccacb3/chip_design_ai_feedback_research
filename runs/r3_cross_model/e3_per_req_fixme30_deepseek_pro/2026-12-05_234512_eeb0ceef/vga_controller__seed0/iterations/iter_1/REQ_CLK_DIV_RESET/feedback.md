### Requirement Group `[REQ_CLK_DIV_RESET]`
Requirement: On reset (reset_n low), the 25 MHz divided clock (clk_25) is cleared to 0.
When reset is released, clk_25 toggles on every rising edge of clk_50,
producing a 25 MHz clock from the 50 MHz input.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: reset_active
Reset released
PASS: reset_active test completed
Starting test: clock_toggle
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_CLK_DIV_RESET.sv:228: FAIL: [REQ_CLK_DIV_RESET] VGA_HS high period expected 1408 clk_50 cycles, got 1410. clk_25 may not be toggling correctly.
       Time: 58590000 Scope: tb_REQ_CLK_DIV_RESET.$unm_blk_35
