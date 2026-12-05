### Requirement Group `[REQ_READ_DATA_FORWARDING]`
Requirement: Read data received from the bus is directly forwarded to the output read data port.
This provides the master with the data returned from a read operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_FORWARDING.sv:72: FAIL: [REQ_READ_DATA_FORWARDING] valid_zero_read_data - o_ack not asserted after acceptance
       Time: 36000 Scope: tb_REQ_READ_DATA_FORWARDING.do_read
