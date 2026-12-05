### Requirement Group `[REQ_DESTINATION_READ]`
Requirement: The reg_dest output is a mux of all registers r0-r15, selected by the one-hot inst_dest signal. The r0 register always reflects the current pc value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: read_dest_r0
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_DESTINATION_READ.sv:118: FAIL: [REQ_DESTINATION_READ] reg_dest mismatch for r2: expected abcd, got 01cd
       Time: 38000 Scope: tb_REQ_DESTINATION_READ.check_dest
