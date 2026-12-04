### Requirement Group `[REQ_FRAME_COMPLETION]`
Requirement: When a full byte has been transmitted and received (TC_BitCnt and CE_OSR), the frame end flag FRE is asserted if DAV is high, indicating the frame is complete. The slave select SS is deasserted (high) when the load signal Ld_OSR is asserted, ending the transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_FRAME_COMPLETION tests...
  Running frame_complete_with_data...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:115: FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame completion
       Time: 46000 Scope: tb_REQ_FRAME_COMPLETION.test_frame_complete_with_data
