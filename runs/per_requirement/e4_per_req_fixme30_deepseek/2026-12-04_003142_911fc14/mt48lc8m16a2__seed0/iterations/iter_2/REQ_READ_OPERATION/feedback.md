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
at time        25 ns ERROR: all banks must be Precharge before Load Mode Register
at time        25 ns ERROR: tRC violation during Load Mode Register
at time        35 ns ERROR: all banks must be Precharge before Load Mode Register
at time        35 ns ERROR: tRC violation during Load Mode Register
at time        35 ns ERROR: tMRD violation during Load Mode Register
at time        45 ns ERROR: all banks must be Precharge before Load Mode Register
at time        45 ns ERROR: tRC violation during Load Mode Register
at time        45 ns ERROR: tMRD violation during Load Mode Register
at time        55 ns ERROR: Bank 0 is not Precharged.
at time        55 ns ERROR: tMRD violation during Activate bank = 0
at time        55 ns ERROR: tRC violation during Activate bank = 0
at time        65 ns ERROR: Bank 0 is not Precharged.
at time        65 ns ERROR: tRC violation during Activate bank = 0
at time        75 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:111: FAIL: [REQ_READ_OPERATION] read_command_cas_latency_3: Read data mismatch. Expected 3524, got zzzz
       Time: 146000 Scope: tb_REQ_READ_OPERATION.check_read
