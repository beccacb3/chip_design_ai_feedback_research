### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: A write command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address. When the write command reaches the head of
the pipeline, data from the DQ bus is written to the addressed memory location. Data
masking via DQM prevents individual byte lanes from being written. This requirement
verifies that write commands are correctly pipelined and that data is written to the
correct bank and column with proper masking.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:23: error: reg Dq; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:23: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:23:      : Port 1 (Dq) of mt48lc8m16a2 is connected to Dq
2 error(s) during elaboration.
