### Requirement Group `[REQ_DATA_SHIFT_IN]`
Requirement: The input shift register ISR captures data from the MISO line. On each CE_ISR event, ISR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The received data is available on RD.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_DATA_SHIFT_IN tests...
  Testing LSB-first capture...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_IN.sv:599: FAIL: [REQ_DATA_SHIFT_IN] Testbench timeout
       Time: 100000000 Scope: tb_REQ_DATA_SHIFT_IN
