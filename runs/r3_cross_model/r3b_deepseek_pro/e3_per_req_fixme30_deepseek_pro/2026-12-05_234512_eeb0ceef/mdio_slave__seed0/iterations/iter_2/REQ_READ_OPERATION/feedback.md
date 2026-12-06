### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_read_opcode_second_bit...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:133: FAIL: [REQ_READ_OPERATION] reg_read not asserted during read data phase
       Time: 552000 Scope: tb_REQ_READ_OPERATION.check_reg_read_asserted
