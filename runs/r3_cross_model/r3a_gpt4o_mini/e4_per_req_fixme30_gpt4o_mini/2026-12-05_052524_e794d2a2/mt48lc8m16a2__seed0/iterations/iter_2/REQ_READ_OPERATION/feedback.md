### Requirement Group `[REQ_READ_OPERATION]`
Requirement: A read command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address, and the CAS latency determines the pipeline
stage. When the read command reaches the head of the pipeline, the data from the
addressed memory location is read and driven onto the DQ bus after the access time.
Data masking via DQM can inhibit output on individual byte lanes. This requirement
verifies that read commands are correctly pipelined and that data is read from the
correct bank and column.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        15 ns ERROR: Bank 0 is not Precharged.
at time        15 ns ERROR: tMRD violation during Activate bank = 0
at time        15 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:198: FAIL: [REQ_READ_OPERATION] Data mismatch at bank 0, col 0. Expected: abcd, Got: zzzz
       Time: 55000 Scope: tb_REQ_READ_OPERATION.check_data
