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
Running test_read_cas3...
at time      2015 ns ERROR: tRP violation during Auto Refresh
at time      2015 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2235 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2365 ns ERROR: tWR violation during Precharge bank 0
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:265: FAIL: [REQ_READ_OPERATION] Read data mismatch. Bank=0, Row=100, Col=10, Expected=abcd, Got=zzzz
       Time: 2456000 Scope: tb_REQ_READ_OPERATION.read_and_check
