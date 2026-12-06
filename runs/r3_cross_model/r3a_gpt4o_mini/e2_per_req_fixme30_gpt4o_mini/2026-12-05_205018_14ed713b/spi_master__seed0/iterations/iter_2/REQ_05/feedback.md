### Requirement Group `[REQ_05]`
Requirement: When the module is idle and the input buffer contains data, the module transitions to busy, asserts slave select, captures the prescaler, bit order, mode, and loads the input buffer into the shift register, also setting the first MOSI bit based on mode and bit order.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_05.sv:92: error: data is not a valid l-value in tb_REQ_05.test_idle_with_data.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_05.sv:11:      : data is declared here as wire.
1 error(s) during elaboration.
