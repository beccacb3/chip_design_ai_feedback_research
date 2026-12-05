### Requirement Group `[REQ_WB_TRANSACTION_START]`
Requirement: When both the address and data FIFOs have entries available (ahead and
dhead differ from neck), the module must initiate a Wishbone write
transaction by asserting cyc and stb. The address, data, and byte
selects presented on the Wishbone bus are taken from the FIFO entries
at the neck pointer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_WB_TRANSACTION_START tests...
  Testing wb_start_condition...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:202: FAIL: [REQ_WB_TRANSACTION_START] stb not asserted when FIFOs have entries
       Time: 100000 Scope: tb_REQ_WB_TRANSACTION_START.test_wb_start_condition
