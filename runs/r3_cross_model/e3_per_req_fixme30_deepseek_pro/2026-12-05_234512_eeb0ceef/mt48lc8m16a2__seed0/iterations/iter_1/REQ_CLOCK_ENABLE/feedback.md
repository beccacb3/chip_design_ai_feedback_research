### Requirement Group `[REQ_CLOCK_ENABLE]`
Requirement: The clock enable signal controls whether the SDRAM responds to clock edges. When CKE is
high, the internal system clock is generated from the external clock. When CKE is low,
the internal system clock is disabled, pausing all synchronous operations. This
requirement verifies that the internal system clock follows the clock enable signal.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting REQ_CLOCK_ENABLE tests
========================================
[TEST] external_clock_high_enabled
at time      2035 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2215 ns ERROR: all banks must be Precharge before Load Mode Register
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_ENABLE.sv:181: FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Read data mismatch. Expected 16'hABCD, got zzzz
       Time: 2325000 Scope: tb_REQ_CLOCK_ENABLE.test_external_clock_high_enabled
