### Requirement Group `[REQ_INDEPENDENT_OPERATION]`
Requirement: Support independent read and write operations across the two clock domains while respecting the full and empty conditions.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_INDEPENDENT_OPERATION tests
==============================================
Test 1: Check initial empty state after reset
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:198: FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal not asserted when FIFO count <= 1. fifo_count=0, aempty=0
       Time: 168000 Scope: tb_REQ_INDEPENDENT_OPERATION.check_aempty
