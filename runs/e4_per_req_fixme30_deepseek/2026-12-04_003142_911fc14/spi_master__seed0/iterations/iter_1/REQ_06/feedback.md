### Requirement Group `[REQ_06]`
Requirement: During busy state, the prescaler counter increments until it reaches the demultiplexed prescaler value, then resets and increments the SPI clock counter.

### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:82: warning: task definition for "initialize_inputs" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:112: warning: task definition for "read_data_from_dut" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:122: warning: task definition for "wait_for_busy" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:131: warning: task definition for "wait_for_idle" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:172: error: Unable to bind wire/reg/memory `dut_prescaler_cnt' in `tb_REQ_06.check_prescaler_counting'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:180: error: Unable to bind wire/reg/memory `dut_prescaler_cnt' in `tb_REQ_06.check_prescaler_counting'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:180: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:200: error: Unable to bind wire/reg/memory `dut_prescaler_cnt' in `tb_REQ_06.check_prescaler_counting'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:237: error: Unable to bind wire/reg/memory `dut_prescaler_cnt' in `tb_REQ_06.check_prescaler_reached'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:237: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:48: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:48: error: Inout port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:48:      : Port 3 (data) of spi_master is connected to data
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:75: error: Unable to bind wire/reg/memory `dut.sck_cnt' in `tb_REQ_06'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:75: error: Unable to elaborate r-value: dut.sck_cnt
10 error(s) during elaboration.
