### Requirement Group `[REQ_READ_DATA_FORWARDING]`
Requirement: Read data received from the bus is directly forwarded to the output read data port.
This provides the master with the data returned from a read operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_FORWARDING.sv:109: FAIL: [REQ_READ_DATA_FORWARDING] o_valid should be asserted after read operation
       Time: 15000 Scope: tb_REQ_READ_DATA_FORWARDING.perform_read_test
