### Requirement Group `[REQ_04]`
Requirement: The prescaler demultiplexer maps values 0 through 7 to terminal counts 1, 3, 7, 15, 31, 63, 127 and 255. The counter advances from zero to the terminal count before advancing the SPI clock counter. The fallback terminal count is one.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing prescaler_zero (terminal count 1)
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_04.sv:181: FAIL: [REQ_04] charreceived not set for prescaler 0
       Time: 335000 Scope: tb_REQ_04.verify_prescaler_terminal_count
