### Requirement Group `[REQ_01]`
Requirement: Reset initializes all internal state, including buffer flags, SPI control signals, shift registers, counters, and output signals.

### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_01.sv:90: warning: task definition for "test_reset_active" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_01.sv:122: warning: task definition for "test_reset_released" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_01.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_01.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_01.sv:29:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
