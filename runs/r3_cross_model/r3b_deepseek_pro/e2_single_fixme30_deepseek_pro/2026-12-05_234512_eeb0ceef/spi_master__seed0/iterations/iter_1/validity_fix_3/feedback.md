### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting spi_master testbench...
[REQ_01] Test 1: Reset initialization
[REQ_01] Reset test passed
[REQ_02] Test 2: Write when buffer empty
[REQ_02] Write when empty test passed
[REQ_03] Test 3: Write when buffer full (send error)
FAIL: [REQ_03] senderr should be 1 when writing to full buffer at time 1510000
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spi_master__seed0/iterations/iter_1/testbench.sv:131: FAIL: Test failed
       Time: 1510000 Scope: tb_spi_master.check_fatal
