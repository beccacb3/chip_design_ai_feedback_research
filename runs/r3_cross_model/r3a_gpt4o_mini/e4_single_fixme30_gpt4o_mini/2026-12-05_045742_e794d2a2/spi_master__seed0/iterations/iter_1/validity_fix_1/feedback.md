### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:80: warning: task definition for "test_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:88: warning: task definition for "test_write_when_empty" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:97: warning: task definition for "test_write_when_full" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:110: warning: task definition for "test_clear_error" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:117: warning: task definition for "test_prescaler" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:141: warning: task definition for "test_idle_with_data" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:148: warning: task definition for "test_busy_state" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:160: warning: task definition for "test_data_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:169: warning: task definition for "test_word_completion" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:177: warning: task definition for "test_character_received" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:184: warning: task definition for "test_read_active" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:192: warning: task definition for "test_spi_clock" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:204: warning: task definition for "test_mosi_output" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:216: warning: task definition for "test_char_received" has an empty port declaration list!
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:206: error: ss is not a valid l-value in tb_spi_master.test_mosi_output.
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:210: error: ss is not a valid l-value in tb_spi_master.test_mosi_output.
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/spi_master__seed0/iterations/iter_1/testbench.sv:29:      : Port 3 (data) of spi_master is connected to data
4 error(s) during elaboration.
