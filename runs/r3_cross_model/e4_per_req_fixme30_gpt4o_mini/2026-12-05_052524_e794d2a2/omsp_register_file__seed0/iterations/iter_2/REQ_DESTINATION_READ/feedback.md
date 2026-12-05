### Requirement Group `[REQ_DESTINATION_READ]`
Requirement: The reg_dest output is a mux of all registers r0-r15, selected by the one-hot inst_dest signal. The r0 register always reflects the current pc value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_DESTINATION_READ.sv:109: FAIL: [REQ_DESTINATION_READ] Expected r          1 to be equal to written value.
       Time: 60000 Scope: tb_REQ_DESTINATION_READ.$ivl_for_loop0
