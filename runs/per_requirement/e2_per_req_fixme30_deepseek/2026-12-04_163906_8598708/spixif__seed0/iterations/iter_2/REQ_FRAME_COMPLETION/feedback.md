### Requirement Group `[REQ_FRAME_COMPLETION]`
Requirement: When a full byte has been transmitted and received (TC_BitCnt and CE_OSR), the frame end flag FRE is asserted if DAV is high, indicating the frame is complete. The slave select SS is deasserted (high) when the load signal Ld_OSR is asserted, ending the transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: frame_complete_with_data
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COMPLETION.sv:98: FAIL: [REQ_FRAME_COMPLETION] FRE not asserted during frame completion
       Time: 337000 Scope: tb_REQ_FRAME_COMPLETION.check_frame_completion
