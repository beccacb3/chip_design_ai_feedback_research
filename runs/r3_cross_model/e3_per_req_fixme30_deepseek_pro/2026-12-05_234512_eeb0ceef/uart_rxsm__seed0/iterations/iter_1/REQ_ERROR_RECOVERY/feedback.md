### Requirement Group `[REQ_ERROR_RECOVERY]`
Requirement: Report parity or framing errors and recover to the waiting state for subsequent reception.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: Starting REQ_ERROR_RECOVERY tests
INFO: Test 1 - Parity error, 8-bit, odd parity, 1 stop bit
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_ERROR_RECOVERY.sv:204: FAIL: [REQ_ERROR_RECOVERY] RxError not asserted when error expected
       Time: 3625000 Scope: tb_REQ_ERROR_RECOVERY.verify_error_recovery
