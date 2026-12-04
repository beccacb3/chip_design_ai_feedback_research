### Requirement Group `[REQ_OUTPUT_MUX_MASTER0]`
Requirement: When muxSel selects master 0 (value 2'b00), the arbiter forwards master 0's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER0.sv:60: FAIL: [REQ_OUTPUT_MUX_MASTER0] Master0 not granted
       Time: 36000 Scope: tb_REQ_OUTPUT_MUX_MASTER0.wait_for_grant_and_check
