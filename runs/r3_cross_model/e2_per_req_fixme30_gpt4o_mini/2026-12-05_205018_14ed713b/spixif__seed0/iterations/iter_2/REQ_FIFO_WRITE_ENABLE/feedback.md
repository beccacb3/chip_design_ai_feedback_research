### Requirement Group `[REQ_FIFO_WRITE_ENABLE]`
Requirement: The FIFO write enable FWE is asserted when the read enable RdEn is set and the terminal count is reached on the input shift clock (TC_BitCnt and CE_ISR), indicating that a full byte has been received and is ready to be written to the FIFO.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_WRITE_ENABLE.sv:91: FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should be asserted after TC_BitCnt.
       Time: 45000 Scope: tb_REQ_FIFO_WRITE_ENABLE.test_fifo_write_ready
