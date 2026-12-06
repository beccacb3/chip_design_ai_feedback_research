### Requirement Group `[REQ_12]`
Requirement: The MOSI output is driven high when slave select is deasserted, otherwise it reflects the internal MOSI signal.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Check MOSI high when SS deasserted (idle)
Test 2: Check MOSI behavior when SS is asserted (active transaction)
Test 3: Check MOSI returns high after SS deasserts
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:98: FAIL: [REQ_12] Timeout waiting for transaction completion
       Time: 100395000 Scope: tb_REQ_12.wait_transaction_done
