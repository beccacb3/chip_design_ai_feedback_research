### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When the write enable signal 'we' is high, data from 'di' is written to the memory location specified by 'a' on the rising edge of the clock 'clk'.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:131: FAIL: [REQ_WRITE_OPERATION] Write occurred when we=0: Address 3 expected 0x00, got xx
       Time: 200000 Scope: tb_REQ_WRITE_OPERATION
