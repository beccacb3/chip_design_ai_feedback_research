### Requirement Group `[REQ_WB_TRANSACTION_START]`
Requirement: When both the address and data FIFOs have entries available (ahead and
dhead differ from neck), the module must initiate a Wishbone write
transaction by asserting cyc and stb. The address, data, and byte
selects presented on the Wishbone bus are taken from the FIFO entries
at the neck pointer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_wb_start_condition...
PASS: test_wb_start_condition
Running test_wb_cyc_asserted...
PASS: test_wb_cyc_asserted
Running test_wb_stb_asserted...
PASS: test_wb_stb_asserted
Running test_wb_addr_nonzero...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:357: FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: o_wb_addr is zero when non-zero address expected
       Time: 495000 Scope: tb_REQ_WB_TRANSACTION_START.test_wb_addr_nonzero
