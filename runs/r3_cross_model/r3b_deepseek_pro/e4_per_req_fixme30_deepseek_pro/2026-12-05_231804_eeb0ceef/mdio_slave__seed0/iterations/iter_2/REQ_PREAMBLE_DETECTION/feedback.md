### Requirement Group `[REQ_PREAMBLE_DETECTION]`
Requirement: The module must detect the MDIO frame preamble and start sequence. The preamble consists of 32 consecutive 1s on the 
MDIO line, followed by a start-of-frame pattern (01). The state machine tracks the preamble using the mdio_run register 
and the cnt_32 counter. The module must only proceed to the address phase after successfully detecting the complete 
preamble and start pattern.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: preamble_start
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:146: FAIL: [REQ_PREAMBLE_DETECTION] Write operation not detected during data phase. reg_write was never asserted.
       Time: 826000 Scope: tb_REQ_PREAMBLE_DETECTION.send_mdio_frame_and_check
