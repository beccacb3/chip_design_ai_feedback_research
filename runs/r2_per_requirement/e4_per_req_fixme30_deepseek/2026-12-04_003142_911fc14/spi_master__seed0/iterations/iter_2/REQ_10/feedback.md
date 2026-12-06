### Requirement Group `[REQ_10]`
Requirement: The data output port drives the output buffer when read is asserted, otherwise it is high-impedance.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_10.sv:104: FAIL: [REQ_10] Read active: data output = 00, expected a5
       Time: 440000 Scope: tb_REQ_10.check_data_output
