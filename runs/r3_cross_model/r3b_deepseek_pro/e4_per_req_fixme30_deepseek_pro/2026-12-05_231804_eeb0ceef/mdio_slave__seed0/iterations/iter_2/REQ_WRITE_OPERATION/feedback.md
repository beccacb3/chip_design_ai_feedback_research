### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When a write operation is decoded (opcode 01), the module must capture the 16-bit data from the MDIO line. The data 
is shifted in serially, MSB first, into the reg_out shift register. After the complete data word is received, the 
reg_write output signal is asserted, and the captured data is presented on the reg_dout output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: write_opcode_detected
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:105: FAIL: [REQ_WRITE_OPERATION] reg_write not asserted when expected (at last data bit sample)
       Time: 655000 Scope: tb_REQ_WRITE_OPERATION.send_16bit_and_capture_write
