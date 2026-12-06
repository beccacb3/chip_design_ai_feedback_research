### Requirement Group `[REQ_NORMAL_CAPTURE]`
Requirement: On posedge clk when rst=0 and se=0, q captures din and drives so=q.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/dffr_async__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMAL_CAPTURE.sv:120: FAIL: [REQ_NORMAL_CAPTURE] scan_mode_preserve: q changed unexpectedly during se=1. Expected 16, got 60
       Time: 106000 Scope: tb_REQ_NORMAL_CAPTURE
