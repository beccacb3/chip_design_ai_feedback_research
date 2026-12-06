### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: A write command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address. When the write command reaches the head of
the pipeline, data from the DQ bus is written to the addressed memory location. Data
masking via DQM prevents individual byte lanes from being written. This requirement
verifies that write commands are correctly pipelined and that data is written to the
correct bank and column with proper masking.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:68: error: Dq is not a valid l-value in tb_REQ_WRITE_OPERATION.write_operation.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:10:      : Dq is declared here as wire.
1 error(s) during elaboration.
