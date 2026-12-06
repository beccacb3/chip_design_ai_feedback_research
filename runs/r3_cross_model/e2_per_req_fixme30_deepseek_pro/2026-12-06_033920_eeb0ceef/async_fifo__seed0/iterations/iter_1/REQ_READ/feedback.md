### Requirement Group `[REQ_READ]`
Requirement: Legal enabled reads retrieve stored data in FIFO order and advance the read pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting async_fifo testbench...
Test 1: Read disabled
Test 2: Read enabled
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_READ.sv:113: FAIL: Read data mismatch. Expected aa, got xx
       Time: 288000 Scope: tb_async_fifo.read_and_check
