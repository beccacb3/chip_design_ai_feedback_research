### Requirement Group `[REQ_11]`
Requirement: The SPI clock output is generated from the internal clock counter, inverted when the clock polarity bit of the mode is set.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_11 testbench
Testing SCK in idle state
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_11.sv:338: FAIL: [REQ_11] Idle SCK should be high for CPOL=1
       Time: 40000 Scope: tb_REQ_11.check_idle_sck
