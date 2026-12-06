### Requirement Group `[REQ_STATUS_OUTPUTS]`
Requirement: The status register r2 drives the status output (bits 8, 2, 1, 0 for V, N, Z, C), the gie output (bit 3), the cpuoff output (bit 4 or combinational next value when r2_wr is active), the oscoff output (bit 5), and the scg1 output (bit 7).

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: status_flags_output
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:121: FAIL: [REQ_STATUS_OUTPUTS] status flags mismatch. Expected 1010, got 0000
       Time: 25000 Scope: tb_REQ_STATUS_OUTPUTS.check_status_flags
