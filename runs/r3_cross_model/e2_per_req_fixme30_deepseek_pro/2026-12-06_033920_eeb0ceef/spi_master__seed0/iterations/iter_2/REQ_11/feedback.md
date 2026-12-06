### Requirement Group `[REQ_11]`
Requirement: The SPI clock output is generated from the internal clock counter, inverted when the clock polarity bit of the mode is set.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_11 testbench: SCK polarity verification
Test 1: CPOL=0 (mode = 2'b00, CPHA=0)
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_11.sv:113: FAIL: [REQ_11] Timeout waiting for transaction completion
       Time: 100395000 Scope: tb_REQ_11.wait_transaction_done
