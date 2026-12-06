### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When the write enable signal 'we' is high, data from 'di' is written to the memory location specified by 'a' on the rising edge of the clock 'clk'.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:46: FAIL: [REQ_WRITE_OPERATION] Data mismatch at address 0: expected aa, got xx
       Time: 15000 Scope: tb_REQ_WRITE_OPERATION.write_and_check
