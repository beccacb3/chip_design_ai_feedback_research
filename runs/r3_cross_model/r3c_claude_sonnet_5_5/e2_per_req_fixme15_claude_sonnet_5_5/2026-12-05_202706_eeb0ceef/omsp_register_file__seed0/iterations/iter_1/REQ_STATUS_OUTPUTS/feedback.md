### Requirement Group `[REQ_STATUS_OUTPUTS]`
Requirement: The status register r2 drives the status output (bits 8, 2, 1, 0 for V, N, Z, C), the gie output (bit 3), the cpuoff output (bit 4 or combinational next value when r2_wr is active), the oscoff output (bit 5), and the scg1 output (bit 7).

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:34: FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write mismatch val=0000
       Time: 111000 Scope: tb_REQ_STATUS_OUTPUTS.wr_sr
