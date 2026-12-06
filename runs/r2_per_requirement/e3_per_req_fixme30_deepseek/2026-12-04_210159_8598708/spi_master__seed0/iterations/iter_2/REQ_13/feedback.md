### Requirement Group `[REQ_13]`
Requirement: The character received output is the XOR of the two character received flags, indicating a pending received character.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_13.sv:113: FAIL: [REQ_13] char_pending_lsb_first - charreceived = 0, expected 1
       Time: 77000 Scope: tb_REQ_13.check_charreceived
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_13.sv:113: FAIL: [REQ_13] char_pending_mode1 - charreceived = 0, expected 1
       Time: 77000 Scope: tb_REQ_13.check_charreceived
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_13.sv:113: FAIL: [REQ_13] char_pending_first_transmission - charreceived = 0, expected 1
       Time: 77000 Scope: tb_REQ_13.check_charreceived
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_13.sv:113: FAIL: [REQ_13] char_pending_after_transmission - charreceived = 0, expected 1
       Time: 77000 Scope: tb_REQ_13.check_charreceived
