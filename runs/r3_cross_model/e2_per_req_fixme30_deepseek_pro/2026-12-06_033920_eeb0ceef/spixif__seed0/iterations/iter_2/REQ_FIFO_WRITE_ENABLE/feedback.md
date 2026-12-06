### Requirement Group `[REQ_FIFO_WRITE_ENABLE]`
Requirement: The FIFO write enable FWE is asserted when the read enable RdEn is set and the terminal count is reached on the input shift clock (TC_BitCnt and CE_ISR), indicating that a full byte has been received and is ready to be written to the FIFO.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting REQ_FIFO_WRITE_ENABLE tests
============================================
Running test_fifo_write_not_ready...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_WRITE_ENABLE.sv:493: FAIL: [REQ_FIFO_WRITE_ENABLE] Global timeout - simulation hung
       Time: 1000000000 Scope: tb_REQ_FIFO_WRITE_ENABLE
