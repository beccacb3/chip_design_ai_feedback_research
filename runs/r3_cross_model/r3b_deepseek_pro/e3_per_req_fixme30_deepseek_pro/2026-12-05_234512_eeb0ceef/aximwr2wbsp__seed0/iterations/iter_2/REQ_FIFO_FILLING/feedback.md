### Requirement Group `[REQ_FIFO_FILLING]`
Requirement: When the filling flag is set, the module continues to capture address
and data beats for the current burst. The length counter decrements on
each accepted beat, and the address FIFO pointer advances. The filling
flag is cleared when the last beat of the burst is accepted. The
address is incremented by the burst increment flag on each beat.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:78: error: port ``f_fifo_ahead'' is not a port of dut.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:78: error: port ``f_fifo_dhead'' is not a port of dut.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:78: error: port ``f_fifo_neck'' is not a port of dut.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:78: error: port ``f_fifo_torso'' is not a port of dut.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:78: error: port ``f_fifo_tail'' is not a port of dut.
5 error(s) during elaboration.
