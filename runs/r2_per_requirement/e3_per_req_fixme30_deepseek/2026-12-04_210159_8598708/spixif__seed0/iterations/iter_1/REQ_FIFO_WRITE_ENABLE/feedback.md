### Requirement Group `[REQ_FIFO_WRITE_ENABLE]`
Requirement: The FIFO write enable FWE is asserted when the read enable RdEn is set and the terminal count is reached on the input shift clock (TC_BitCnt and CE_ISR), indicating that a full byte has been received and is ready to be written to the FIFO.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing fifo_write_ready - MSB first, Mode 0
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_WRITE_ENABLE.sv:88: FAIL: [REQ_FIFO_WRITE_ENABLE] MSB_Mode0: FWE not asserted after full byte transfer
       Time: 250000 Scope: tb_REQ_FIFO_WRITE_ENABLE.check_fwe_after_transfer
