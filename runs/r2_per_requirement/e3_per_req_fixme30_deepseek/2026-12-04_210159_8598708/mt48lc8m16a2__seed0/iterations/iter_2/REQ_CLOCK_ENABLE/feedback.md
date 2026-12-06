### Requirement Group `[REQ_CLOCK_ENABLE]`
Requirement: The clock enable signal controls whether the SDRAM responds to clock edges. When CKE is
high, the internal system clock is generated from the external clock. When CKE is low,
the internal system clock is disabled, pausing all synchronous operations. This
requirement verifies that the internal system clock follows the clock enable signal.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing external_clock_high_enabled...
at time        25 ns ERROR: all banks must be Precharge before Load Mode Register
at time        25 ns ERROR: tRC violation during Load Mode Register
at time        35 ns ERROR: all banks must be Precharge before Load Mode Register
at time        35 ns ERROR: tRC violation during Load Mode Register
at time        35 ns ERROR: tMRD violation during Load Mode Register
at time        45 ns ERROR: all banks must be Precharge before Load Mode Register
at time        45 ns ERROR: tRC violation during Load Mode Register
at time        45 ns ERROR: tMRD violation during Load Mode Register
at time        55 ns ERROR: Bank 0 is not Precharged.
at time        55 ns ERROR: tMRD violation during Activate bank = 0
at time        55 ns ERROR: tRC violation during Activate bank = 0
at time        65 ns ERROR: Bank 0 is not Precharged.
at time        65 ns ERROR: tRC violation during Activate bank = 0
at time        75 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_ENABLE.sv:192: FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled - data mismatch
       Time: 180000 Scope: tb_REQ_CLOCK_ENABLE.test_external_clock_high_enabled
