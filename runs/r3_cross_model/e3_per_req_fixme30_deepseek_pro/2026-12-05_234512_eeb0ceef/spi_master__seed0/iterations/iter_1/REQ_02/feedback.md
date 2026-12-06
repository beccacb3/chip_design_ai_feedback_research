### Requirement Group `[REQ_02]`
Requirement: When a write is requested and the input buffer is empty, the data is captured into the input buffer and the buffer-full flag is toggled, along with storing the prescaler value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_02 test: Write when buffer empty
Test 1: Basic write when buffer empty
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_02.sv:148: FAIL: [REQ_02] After write, buffempty should be 0, got 1
       Time: 35000 Scope: tb_REQ_02
