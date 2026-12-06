### Requirement Group `[REQ_STATUS_OUTPUTS]`
Requirement: The status register r2 drives the status output (bits 8, 2, 1, 0 for V, N, Z, C), the gie output (bit 3), the cpuoff output (bit 4 or combinational next value when r2_wr is active), the oscoff output (bit 5), and the scg1 output (bit 7).

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:117: FAIL: [REQ_STATUS_OUTPUTS] GIE output not set correctly
       Time: 30000 Scope: tb_REQ_STATUS_OUTPUTS.test_gie_output_set
