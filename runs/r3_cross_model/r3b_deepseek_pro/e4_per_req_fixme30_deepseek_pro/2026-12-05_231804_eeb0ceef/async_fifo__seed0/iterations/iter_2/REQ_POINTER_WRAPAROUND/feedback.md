### Requirement Group `[REQ_POINTER_WRAPAROUND]`
Requirement: Convert pointers between binary and Gray code and calculate occupancy correctly across wraparound.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_POINTER_WRAPAROUND tests...
Test: write_count_normal
Test: read_count_normal
Test: write_count_wrapped
Test: read_count_wrapped
Test: multiple wraparounds
Test: afull/aempty during wraparound
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:287: FAIL: [REQ_POINTER_WRAPAROUND] afull not asserted when FIFO has 3/4 entries
       Time: 1585000 Scope: tb_REQ_POINTER_WRAPAROUND
