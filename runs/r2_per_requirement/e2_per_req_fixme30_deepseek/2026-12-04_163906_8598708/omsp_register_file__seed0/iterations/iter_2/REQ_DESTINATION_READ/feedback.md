### Requirement Group `[REQ_DESTINATION_READ]`
Requirement: The reg_dest output is a mux of all registers r0-r15, selected by the one-hot inst_dest signal. The r0 register always reflects the current pc value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_DESTINATION_READ.sv:107: FAIL: [REQ_DESTINATION_READ] read_dest_r1: reg_dest = 1110, expected 1111
       Time: 31000 Scope: tb_REQ_DESTINATION_READ.check_reg_dest
