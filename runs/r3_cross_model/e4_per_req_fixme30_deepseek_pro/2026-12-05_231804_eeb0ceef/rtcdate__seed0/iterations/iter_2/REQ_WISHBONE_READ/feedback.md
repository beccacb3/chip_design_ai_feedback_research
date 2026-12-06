### Requirement Group `[REQ_WISHBONE_READ]`
Requirement: The Wishbone interface provides read access to the current date. The output data bus presents the year, month, and day in a packed format: {2'h0, r_year, 3'h0, r_mon, 2'h0, r_day}. The acknowledge signal is asserted when a valid bus cycle and strobe are present. The stall signal is always deasserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_READ.sv:183: FAIL: [REQ_WISHBONE_READ] Read data mismatch. Got 01000101, expected 01fa011c
       Time: 150000 Scope: tb_REQ_WISHBONE_READ.$unm_blk_21
