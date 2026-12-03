### Requirement Group `[REQ_WRITE_DISABLED]`
Requirement: When the write enable signal 'we' is low, no data is written to the memory, and the memory content remains unchanged.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-02_042709_3537a93/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DISABLED.sv:208: FAIL: [REQ_WRITE_DISABLED] Memory changed at address 5 when we=0
       Time: 852000 Scope: tb_REQ_WRITE_DISABLED
