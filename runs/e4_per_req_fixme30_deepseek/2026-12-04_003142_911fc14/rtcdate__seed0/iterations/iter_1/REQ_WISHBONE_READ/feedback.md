### Requirement Group `[REQ_WISHBONE_READ]`
Requirement: The Wishbone interface provides read access to the current date. The output data bus presents the year, month, and day in a packed format: {2'h0, r_year, 3'h0, r_mon, 2'h0, r_day}. The acknowledge signal is asserted when a valid bus cycle and strobe are present. The stall signal is always deasserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_WISHBONE_READ.sv:72: FAIL: [REQ_WISHBONE_READ] Read data mismatch. Expected 07e80c0f, got 07080101
       Time: 50000 Scope: tb_REQ_WISHBONE_READ.wb_read_check
