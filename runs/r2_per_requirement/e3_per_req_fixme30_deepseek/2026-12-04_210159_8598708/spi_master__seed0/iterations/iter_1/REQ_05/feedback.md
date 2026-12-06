### Requirement Group `[REQ_05]`
Requirement: When the module is idle and the input buffer contains data, the module transitions to busy, asserts slave select, captures the prescaler, bit order, mode, and loads the input buffer into the shift register, also setting the first MOSI bit based on mode and bit order.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_05.sv:137: FAIL: [REQ_05] First MOSI bit mismatch for mode=0 lsb=0 data=a5 expected=1 got=z
       Time: 105000 Scope: tb_REQ_05.check_idle_to_busy
