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
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:100: FAIL: [REQ_RESET] reset_asserted: o_axi_awready not cleared (0x1)
       Time: 26000 Scope: tb_REQ_RESET.check_reset_state
