### Requirement Group `[REQ_DATA_SHIFT_IN]`
Requirement: The input shift register ISR captures data from the MISO line. On each CE_ISR event, ISR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The received data is available on RD.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: LSB-first capture (Mode 0)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_IN.sv:80: FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE assertion
       Time: 1000085000 Scope: tb_REQ_DATA_SHIFT_IN.start_transaction
