### Requirement Group `[REQ_WISHBONE_WRITE]`
Requirement: When a valid Wishbone write operation occurs (i_wb_cyc, i_wb_stb, and i_wb_we are all asserted), the day, month, and year registers are updated from the write data. The day is taken from bits [5:0], the month from bits [12:8], and the year from bits [29:16]. If the corresponding byte of write data is 0xFF, that register is not updated.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_WISHBONE_WRITE.sv:90: FAIL: [REQ_WISHBONE_WRITE] Month not updated correctly
       Time: 25000 Scope: tb_REQ_WISHBONE_WRITE.write_and_check
