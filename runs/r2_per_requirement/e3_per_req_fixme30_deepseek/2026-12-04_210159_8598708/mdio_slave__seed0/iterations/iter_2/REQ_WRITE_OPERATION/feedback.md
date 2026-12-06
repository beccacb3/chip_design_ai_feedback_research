### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When a write operation is decoded (opcode 01), the module must capture the 16-bit data from the MDIO line. The data 
is shifted in serially, MSB first, into the reg_out shift register. After the complete data word is received, the 
reg_write output signal is asserted, and the captured data is presented on the reg_dout output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_WRITE_OPERATION] Starting write_opcode_detected test
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:128: FAIL: [REQ_WRITE_OPERATION] write_opcode_detected - reg_write never asserted (timeout)
       Time: 1685000 Scope: tb_REQ_WRITE_OPERATION.check_write_operation
