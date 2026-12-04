### Requirement Group `[REQ_OUTPUT_MUX_MASTER2]`
Requirement: When muxSel selects master 2 (value 2'b10), the arbiter forwards master 2's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:107: FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 1: gnt2 not asserted
       Time: 26000 Scope: tb_REQ_OUTPUT_MUX_MASTER2.grant_master2_and_check
