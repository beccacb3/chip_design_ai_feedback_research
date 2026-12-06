### Requirement Group `[REQ_13]`
Requirement: The character received output is the XOR of the two character received flags, indicating a pending received character.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: char_pending - Verify charreceived toggles after a transaction
Test 1 PASSED
Test 2: no_char_pending - Verify charreceived is low when no character is pending
Test 2 PASSED
Test 3: Multiple transactions - Verify charreceived toggles correctly
Test 3 PASSED
Test 4: charreceived toggles on each transaction without intermediate read
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_13.sv:251: FAIL: [REQ_13] charreceived should be low after second transaction without read (XOR of two set flags)
       Time: 2390000 Scope: tb_REQ_13.$unm_blk_26
