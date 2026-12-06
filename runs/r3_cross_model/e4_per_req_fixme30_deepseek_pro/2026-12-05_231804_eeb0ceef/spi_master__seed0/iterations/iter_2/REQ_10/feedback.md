### Requirement Group `[REQ_10]`
Requirement: The data output port drives the output buffer when read is asserted, otherwise it is high-impedance.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Checking high-impedance when rd is inactive
Test 2: Checking data bus drives output buffer when rd is active
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_10.sv:61: FAIL: [REQ_10] Simulation timed out
       Time: 1000000000 Scope: tb_REQ_10
