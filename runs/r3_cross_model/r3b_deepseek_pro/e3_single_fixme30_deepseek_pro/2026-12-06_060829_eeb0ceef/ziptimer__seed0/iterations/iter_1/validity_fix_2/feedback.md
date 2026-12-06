### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
[REQ_WB_STALL] PASS: o_wb_stall is deasserted
[REQ_WB_ACKNOWLEDGE] PASS: No ack without strobe
[REQ_WB_ACKNOWLEDGE] PASS: Ack on write
[REQ_WB_ACKNOWLEDGE] PASS: Ack on read
FATAL: /work/runs/r3_cross_model/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef/ziptimer__seed0/iterations/iter_1/testbench.sv:164: [REQ_RUNNING_CONTROL] FAIL: Timer should be running but value did not decrement
       Time: 166000 Scope: tb_ziptimer.check_running_via_behavior
