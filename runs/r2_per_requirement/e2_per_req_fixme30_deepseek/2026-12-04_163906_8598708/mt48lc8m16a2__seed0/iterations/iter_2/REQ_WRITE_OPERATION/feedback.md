### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: A write command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address. When the write command reaches the head of
the pipeline, data from the DQ bus is written to the addressed memory location. Data
masking via DQM prevents individual byte lanes from being written. This requirement
verifies that write commands are correctly pipelined and that data is written to the
correct bank and column with proper masking.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_command...
at time        35 ns ERROR: Bank 0 is not Precharged.
at time        35 ns ERROR: tMRD violation during Activate bank = 0
at time        35 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:165: FAIL: [REQ_WRITE_OPERATION] write_command: expected 16'hA5A5, got zzzz
       Time: 86000 Scope: tb_REQ_WRITE_OPERATION.test_write_command
