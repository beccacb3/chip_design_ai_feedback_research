### Requirement Group `[REQ_WB_ACKNOWLEDGE]`
Requirement: Generates the Wishbone acknowledge signal. The acknowledge is asserted on the clock
cycle following a valid bus cycle with strobe asserted, indicating completion of the
read or write operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:78: FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid write with strobe.
       Time: 15000 Scope: tb_REQ_WB_ACKNOWLEDGE.test_ack_cycle_strobe
