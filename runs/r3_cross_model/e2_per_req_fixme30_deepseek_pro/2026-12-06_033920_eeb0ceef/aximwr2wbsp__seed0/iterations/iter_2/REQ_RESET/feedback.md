### Requirement Group `[REQ_RESET]`
Requirement: When the active-low reset is asserted, all internal state and output
control signals must be cleared to their reset values. This includes
FIFO pointers, length counters, filling flag, Wishbone cycle/strobe,
error state, and error FIFO. The reset behavior takes precedence over
any other concurrent operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting RESET ASSERTED scenario
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:138: FAIL: [REQ_RESET] o_axi_awready not 0 during reset, got 1
       Time: 25000 Scope: tb_REQ_RESET.check_reset_values
