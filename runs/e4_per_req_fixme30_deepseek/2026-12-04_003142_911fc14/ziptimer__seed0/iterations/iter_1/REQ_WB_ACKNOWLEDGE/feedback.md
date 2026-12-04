### Requirement Group `[REQ_WB_ACKNOWLEDGE]`
Requirement: Generates the Wishbone acknowledge signal. The acknowledge is asserted on the clock
cycle following a valid bus cycle with strobe asserted, indicating completion of the
read or write operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write ack with cycle and strobe...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:54: FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted on clock cycle after valid bus cycle
       Time: 45000 Scope: tb_REQ_WB_ACKNOWLEDGE.wb_write
