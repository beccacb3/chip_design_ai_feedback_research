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
Test: read_bank0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:184: FAIL: [REQ_READ_OPERATION] Read data mismatch. Bank=0, Col=10, Expected=0xaaaa, Got=0xzzzz
       Time: 2386000 Scope: tb_REQ_READ_OPERATION.read_and_check
