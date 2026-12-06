### Requirement Group `[REQ_11]`
Requirement: The SPI clock output is generated from the internal clock counter, inverted when the clock polarity bit of the mode is set.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing CPOL=0 (mode=00)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_11.sv:106: FAIL: [REQ_11] Timeout waiting for charreceived toggle
       Time: 100925000 Scope: tb_REQ_11.wait_char_received
