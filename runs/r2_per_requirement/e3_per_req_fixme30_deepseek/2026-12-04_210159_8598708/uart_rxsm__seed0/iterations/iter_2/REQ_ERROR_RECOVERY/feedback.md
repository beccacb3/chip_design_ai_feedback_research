### Requirement Group `[REQ_ERROR_RECOVERY]`
Requirement: Report parity or framing errors and recover to the waiting state for subsequent reception.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Parity error with 8-bit data, even parity
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_1/req_tbs/tb_REQ_ERROR_RECOVERY.sv:87: FAIL: [REQ_ERROR_RECOVERY] DUT not in idle state before frame
       Time: 26000 Scope: tb_REQ_ERROR_RECOVERY.send_uart_frame
