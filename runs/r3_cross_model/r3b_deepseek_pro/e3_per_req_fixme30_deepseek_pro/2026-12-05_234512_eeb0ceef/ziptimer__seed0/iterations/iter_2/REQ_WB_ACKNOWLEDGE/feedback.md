### Requirement Group `[REQ_WB_ACKNOWLEDGE]`
Requirement: Generates the Wishbone acknowledge signal. The acknowledge is asserted on the clock
cycle following a valid bus cycle with strobe asserted, indicating completion of the
read or write operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: ack_cycle_strobe for write
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:76: FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not asserted on cycle following valid bus cycle with strobe (write)
       Time: 46000 Scope: tb_REQ_WB_ACKNOWLEDGE.wb_write_and_check
