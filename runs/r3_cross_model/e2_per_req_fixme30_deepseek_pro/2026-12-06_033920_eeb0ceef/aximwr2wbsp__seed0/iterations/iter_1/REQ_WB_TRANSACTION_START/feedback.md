### Requirement Group `[REQ_WB_TRANSACTION_START]`
Requirement: When both the address and data FIFOs have entries available (ahead and
dhead differ from neck), the module must initiate a Wishbone write
transaction by asserting cyc and stb. The address, data, and byte
selects presented on the Wishbone bus are taken from the FIFO entries
at the neck pointer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: wb_start_condition
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:175: FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch. Expected 0x2000000, got 0x0
       Time: 105000 Scope: tb_REQ_WB_TRANSACTION_START.check_wb_signals
