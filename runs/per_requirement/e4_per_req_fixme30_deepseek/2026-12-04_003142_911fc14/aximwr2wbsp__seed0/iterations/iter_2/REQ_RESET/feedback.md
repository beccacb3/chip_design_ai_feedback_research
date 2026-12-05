### Requirement Group `[REQ_RESET]`
Requirement: When the active-low reset is asserted, all internal state and output
control signals must be cleared to their reset values. This includes
FIFO pointers, length counters, filling flag, Wishbone cycle/strobe,
error state, and error FIFO. The reset behavior takes precedence over
any other concurrent operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RESET testbench...
  Testing reset_asserted scenario...
  reset_asserted scenario passed
  Testing reset_release scenario...
  reset_release scenario passed
  Testing reset during active operation...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:116: FAIL: [REQ_RESET] reset_during_operation: o_wb_data not cleared (0xdeadbeef)
       Time: 106000 Scope: tb_REQ_RESET.check_reset_state
