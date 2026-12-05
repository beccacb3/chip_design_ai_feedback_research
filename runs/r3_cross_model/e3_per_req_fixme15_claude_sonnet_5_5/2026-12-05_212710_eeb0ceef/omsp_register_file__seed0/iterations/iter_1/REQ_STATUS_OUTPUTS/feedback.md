### Requirement Group `[REQ_STATUS_OUTPUTS]`
Requirement: The status register r2 drives the status output (bits 8, 2, 1, 0 for V, N, Z, C), the gie output (bit 3), the cpuoff output (bit 4 or combinational next value when r2_wr is active), the oscoff output (bit 5), and the scg1 output (bit 7).

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:35: FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write val 0020
       Time: 171000 Scope: tb_REQ_STATUS_OUTPUTS.wr_sr
