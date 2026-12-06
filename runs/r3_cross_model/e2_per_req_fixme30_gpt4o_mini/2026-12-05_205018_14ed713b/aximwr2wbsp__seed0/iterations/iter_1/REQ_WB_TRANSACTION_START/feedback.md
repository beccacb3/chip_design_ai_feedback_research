### Requirement Group `[REQ_WB_TRANSACTION_START]`
Requirement: When both the address and data FIFOs have entries available (ahead and
dhead differ from neck), the module must initiate a Wishbone write
transaction by asserting cyc and stb. The address, data, and byte
selects presented on the Wishbone bus are taken from the FIFO entries
at the neck pointer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:121: FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted
       Time: 25000 Scope: tb_REQ_WB_TRANSACTION_START
