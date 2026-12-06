### Requirement Group `[REQ_WB_ACKNOWLEDGE]`
Requirement: Generates the Wishbone acknowledge signal. The acknowledge is asserted on the clock
cycle following a valid bus cycle with strobe asserted, indicating completion of the
read or write operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:64: FAIL: [REQ_WB_ACKNOWLEDGE] ack not cleared by reset
       Time: 520000 Scope: tb_REQ_WB_ACKNOWLEDGE
