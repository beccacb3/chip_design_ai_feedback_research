### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: A write command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address. When the write command reaches the head of
the pipeline, data from the DQ bus is written to the addressed memory location. Data
masking via DQM prevents individual byte lanes from being written. This requirement
verifies that write commands are correctly pipelined and that data is written to the
correct bank and column with proper masking.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        25 ns ERROR: tRAS violation during Precharge bank 0
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:178: FAIL: [REQ_WRITE_OPERATION] Data mismatch at Bank 0, Column 0. Expected: a5a5, Got: xxxx
       Time: 40000 Scope: tb_REQ_WRITE_OPERATION.verify_data
