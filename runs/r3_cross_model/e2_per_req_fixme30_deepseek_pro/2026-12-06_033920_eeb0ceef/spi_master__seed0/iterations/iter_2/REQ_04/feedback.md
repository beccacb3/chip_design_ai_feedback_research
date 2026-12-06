### Requirement Group `[REQ_04]`
Requirement: The prescaler demultiplexer maps values 0 through 7 to terminal counts 1, 3, 7, 15, 31, 63, 127 and 255. The counter advances from zero to the terminal count before advancing the SPI clock counter. The fallback terminal count is one.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_04: Prescaler Demultiplexer Tests
==============================================
Testing prescaler = 0 (expected terminal count = 1, expected SCK half-period = 2 clk cycles, full period = 4 clk cycles)
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_04.sv:200: FAIL: [REQ_04] Prescaler 0: Expected SCK half-period = 2 clk cycles, measured 0 clk cycles
       Time: 65000 Scope: tb_REQ_04.test_prescaler
