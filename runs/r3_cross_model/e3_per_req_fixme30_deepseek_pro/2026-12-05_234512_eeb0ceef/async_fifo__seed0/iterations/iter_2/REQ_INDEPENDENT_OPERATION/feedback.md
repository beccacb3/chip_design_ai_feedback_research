### Requirement Group `[REQ_INDEPENDENT_OPERATION]`
Requirement: Support independent read and write operations across the two clock domains while respecting the full and empty conditions.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_INDEPENDENT_OPERATION tests
==============================================
Test 1: Check initial empty state after reset
  PASSED
Test 2: Write-only scenario (fill FIFO completely)
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:217: FAIL: [REQ_INDEPENDENT_OPERATION] Afull signal not asserted when FIFO count >= 3. fifo_count=4, afull=0
       Time: 310000 Scope: tb_REQ_INDEPENDENT_OPERATION.check_afull
