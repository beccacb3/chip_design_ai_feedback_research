### Requirement Group `[REQ_STATUS_OUTPUTS]`
Requirement: The status register r2 drives the status output (bits 8, 2, 1, 0 for V, N, Z, C), the gie output (bit 3), the cpuoff output (bit 4 or combinational next value when r2_wr is active), the oscoff output (bit 5), and the scg1 output (bit 7).

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:157: FAIL: [REQ_STATUS_OUTPUTS] status_flags_output: gie mismatch. Expected 1, got 0
       Time: 60000 Scope: tb_REQ_STATUS_OUTPUTS.check_status_outputs
