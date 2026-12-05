### Requirement Group `[REQ_DESTINATION_READ]`
Requirement: The reg_dest output is a mux of all registers r0-r15, selected by the one-hot inst_dest signal. The r0 register always reflects the current pc value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_DESTINATION_READ.sv:44: FAIL: [REQ_DESTINATION_READ] r1 read 1b48 expected 1b49
       Time: 335000 Scope: tb_REQ_DESTINATION_READ.rd
