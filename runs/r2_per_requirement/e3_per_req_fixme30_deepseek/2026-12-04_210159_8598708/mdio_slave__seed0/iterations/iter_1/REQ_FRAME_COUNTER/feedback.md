### Requirement Group `[REQ_FRAME_COUNTER]`
Requirement: The module must maintain a frame counter (cnt_32) to track progress through the 32-bit MDIO frame. The counter 
increments on each active clock cycle during the frame and resets to zero when the frame is complete or when an 
error condition causes the module to return to the idle state. The counter value is used to generate phase 
completion flags (ok_5, ok_10, ok_16, ok_32).


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COUNTER.sv:33: error: Unresolved net/uwire mdio cannot have multiple drivers.
1 error(s) during elaboration.
