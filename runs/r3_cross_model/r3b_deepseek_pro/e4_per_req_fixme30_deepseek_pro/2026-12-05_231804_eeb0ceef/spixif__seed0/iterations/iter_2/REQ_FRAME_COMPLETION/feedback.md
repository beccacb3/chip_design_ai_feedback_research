### Requirement Group `[REQ_FRAME_COMPLETION]`
Requirement: When a full byte has been transmitted and received (TC_BitCnt and CE_OSR), the frame end flag FRE is asserted if DAV is high, indicating the frame is complete. The slave select SS is deasserted (high) when the load signal Ld_OSR is asserted, ending the transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting REQ_FRAME_COMPLETION tests
============================================
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COMPLETION.sv:254: FAIL: [REQ_FRAME_COMPLETION] SS should be high after reset, got 0
       Time: 65000 Scope: tb_REQ_FRAME_COMPLETION
