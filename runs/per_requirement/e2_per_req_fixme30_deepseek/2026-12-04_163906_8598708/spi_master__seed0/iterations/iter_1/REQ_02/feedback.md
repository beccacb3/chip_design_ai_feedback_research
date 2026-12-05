### Requirement Group `[REQ_02]`
Requirement: When a write is requested and the input buffer is empty, the data is captured into the input buffer and the buffer-full flag is toggled, along with storing the prescaler value.

### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_02.sv:50: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_02.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_02.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_02.sv:29:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
