### Requirement Group `[REQ_FRAME_COMPLETION]`
Requirement: When a full byte has been transmitted and received (TC_BitCnt and CE_OSR), the frame end flag FRE is asserted if DAV is high, indicating the frame is complete. The slave select SS is deasserted (high) when the load signal Ld_OSR is asserted, ending the transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COMPLETION.sv:85: FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data.
       Time: 40000 Scope: tb_REQ_FRAME_COMPLETION.test_frame_complete_with_data
