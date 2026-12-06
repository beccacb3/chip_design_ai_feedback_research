### Requirement Group `[REQ_CLOCK_ENABLE]`
Requirement: The clock enable signal controls whether the SDRAM responds to clock edges. When CKE is
high, the internal system clock is generated from the external clock. When CKE is low,
the internal system clock is disabled, pausing all synchronous operations. This
requirement verifies that the internal system clock follows the clock enable signal.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_CLOCK_ENABLE tests...
  Testing external_clock_high_enabled...
at time        35 ns ERROR: Bank 0 is not Precharged.
at time        35 ns ERROR: tRC violation during Activate bank = 0
at time        85 ns ERROR: tWR violation during Precharge all bank
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_ENABLE.sv:184: FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Data mismatch. Expected a5a5, got zzzz
       Time: 180000 Scope: tb_REQ_CLOCK_ENABLE.test_external_clock_high_enabled
