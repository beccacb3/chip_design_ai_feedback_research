### Requirement Group `[REQ_DATA_SHIFT_IN]`
Requirement: The input shift register ISR captures data from the MISO line. On each CE_ISR event, ISR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The received data is available on RD.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_IN.sv:93: FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture failed
       Time: 50000 Scope: tb_REQ_DATA_SHIFT_IN.lsb_first_capture
