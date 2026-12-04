### Requirement Group `[REQ_FRAME_COUNTER]`
Requirement: The module must maintain a frame counter (cnt_32) to track progress through the 32-bit MDIO frame. The counter 
increments on each active clock cycle during the frame and resets to zero when the frame is complete or when an 
error condition causes the module to return to the idle state. The counter value is used to generate phase 
completion flags (ok_5, ok_10, ok_16, ok_32).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing counter_enabled...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COUNTER.sv:132: FAIL: [REQ_FRAME_COUNTER] Write signal mismatch: expected 1, got 0
       Time: 666000 Scope: tb_REQ_FRAME_COUNTER.send_mdio_frame
