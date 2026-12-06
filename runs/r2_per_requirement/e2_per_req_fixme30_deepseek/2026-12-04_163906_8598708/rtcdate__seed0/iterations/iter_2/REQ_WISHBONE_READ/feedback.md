### Requirement Group `[REQ_WISHBONE_READ]`
Requirement: The Wishbone interface provides read access to the current date. The output data bus presents the year, month, and day in a packed format: {2'h0, r_year, 3'h0, r_mon, 2'h0, r_day}. The acknowledge signal is asserted when a valid bus cycle and strobe are present. The stall signal is always deasserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_READ.sv:96: FAIL: [REQ_WISHBONE_READ] Data format mismatch. Expected: fd00081d, Got: 07080201
       Time: 61000 Scope: tb_REQ_WISHBONE_READ.check_read_format
