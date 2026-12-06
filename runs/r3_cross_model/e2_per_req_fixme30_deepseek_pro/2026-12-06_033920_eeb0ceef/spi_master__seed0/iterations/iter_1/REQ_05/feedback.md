### Requirement Group `[REQ_05]`
Requirement: When the module is idle and the input buffer contains data, the module transitions to busy, asserts slave select, captures the prescaler, bit order, mode, and loads the input buffer into the shift register, also setting the first MOSI bit based on mode and bit order.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_05.sv:65: warning: task definition for "release_data" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_05.sv:71: warning: task definition for "do_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_05.sv:199: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_05.sv:199: Syntax in assignment statement l-value.
