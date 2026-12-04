### Requirement Group `[REQ_04]`
Requirement: The prescaler demultiplexer maps values 0 through 7 to terminal counts 1, 3, 7, 15, 31, 63, 127 and 255. The counter advances from zero to the terminal count before advancing the SPI clock counter. The fallback terminal count is one.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_04] Prescaler 0: SCK period = 40000 ns (expected ~40 ns)
INFO: [REQ_04] Prescaler 1: SCK period = 80000 ns (expected ~80 ns)
INFO: [REQ_04] Prescaler 2: SCK period = 160000 ns (expected ~160 ns)
INFO: [REQ_04] Prescaler 3: SCK period = 320000 ns (expected ~320 ns)
INFO: [REQ_04] Prescaler 4: SCK period = 640000 ns (expected ~640 ns)
INFO: [REQ_04] Prescaler 5: SCK period = 1280000 ns (expected ~1280 ns)
INFO: [REQ_04] Prescaler 6: SCK period = 2560000 ns (expected ~2560 ns)
INFO: [REQ_04] Prescaler 7: SCK period = 5120000 ns (expected ~5120 ns)
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_04.sv:274: FAIL: [REQ_04] Testbench timeout
       Time: 200000000 Scope: tb_REQ_04
