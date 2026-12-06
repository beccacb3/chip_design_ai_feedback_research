### Requirement Group `[REQ_WB_ACKNOWLEDGE]`
Requirement: Generates the Wishbone acknowledge signal. The acknowledge is asserted on the clock
cycle following a valid bus cycle with strobe asserted, indicating completion of the
read or write operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write acknowledge...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:62: FAIL: [REQ_WB_ACKNOWLEDGE] Write ack should only be asserted for one clock cycle
       Time: 60000 Scope: tb_REQ_WB_ACKNOWLEDGE.wb_write
