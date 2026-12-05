### Requirement Group `[REQ_BIT_COUNTING]`
Requirement: The bit counter BitCnt tracks the progress of the SPI transfer. It is reset to 7 when a new transfer starts (Ld) or when the terminal count is reached. It decrements on each CE_BitCnt event. The terminal count TC_BitCnt is asserted when the counter reaches zero.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:37: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:69: warning: task definition for "check_bit_counter" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:110: warning: task definition for "test_bit_counter_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:139: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:139: Syntax in assignment statement l-value.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:140: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:140: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:126: warning: task definition for "test_bit_counter_decrement" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:170: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:170: Syntax in assignment statement l-value.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:159: warning: task definition for "test_terminal_count_reached" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:204: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:204: Syntax in assignment statement l-value.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:205: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:205: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:195: warning: task definition for "test_lsb_first" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:231: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:231: Syntax in assignment statement l-value.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:223: warning: task definition for "test_spi_modes" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:286: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:286: Syntax in assignment statement l-value.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:279: warning: task definition for "test_rates" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:344: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:346: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:347: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:351: Syntax in assignment statement l-value.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:375: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:376: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:378: syntax error
I give up.
