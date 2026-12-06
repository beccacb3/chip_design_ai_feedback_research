### Requirement Group `[REQ_CLOCK_ENABLE]`
Requirement: The clock enable signal controls whether the SDRAM responds to clock edges. When CKE is
high, the internal system clock is generated from the external clock. When CKE is low,
the internal system clock is disabled, pausing all synchronous operations. This
requirement verifies that the internal system clock follows the clock enable signal.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time      2035 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2115 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2195 ns ERROR: all banks must be Precharge before Load Mode Register
Test: external_clock_high_enabled
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_ENABLE.sv:253: FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Read data mismatch. Expected a5a5, got zzzz
       Time: 2325000 Scope: tb_REQ_CLOCK_ENABLE.$unm_blk_149
