### Requirement Group `[REQ_WB_TRANSACTION_START]`
Requirement: When both the address and data FIFOs have entries available (ahead and
dhead differ from neck), the module must initiate a Wishbone write
transaction by asserting cyc and stb. The address, data, and byte
selects presented on the Wishbone bus are taken from the FIFO entries
at the neck pointer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:203: FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero - addr mismatch: expected 0000001, got 0000000
       Time: 95000 Scope: tb_REQ_WB_TRANSACTION_START.check_wb_start
