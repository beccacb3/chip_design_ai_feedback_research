### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When a write operation is decoded (opcode 01), the module must capture the 16-bit data from the MDIO line. The data 
is shifted in serially, MSB first, into the reg_out shift register. After the complete data word is received, the 
reg_write output signal is asserted, and the captured data is presented on the reg_dout output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Simulation timed out.
