### Requirement Group `[REQ_02]`
Requirement: When a write is requested and the input buffer is empty, the data is captured into the input buffer and the buffer-full flag is toggled, along with storing the prescaler value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Testing REQ_02: Write when buffer empty ===
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_02.sv:144: FAIL: [REQ_02] After write, buffempty should be 0, got 1
       Time: 45000 Scope: tb_REQ_02.$unm_blk_24
