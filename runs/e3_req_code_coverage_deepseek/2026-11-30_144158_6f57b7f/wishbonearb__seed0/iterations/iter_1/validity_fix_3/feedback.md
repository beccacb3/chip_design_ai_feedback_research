### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
[REQ_RESET] reset_active PASSED
[REQ_RESET] reset_active_with_master0_request PASSED
[REQ_RESET] reset_active_with_master1_request PASSED
[REQ_RESET] reset_active_with_master2_request PASSED
[REQ_REQUEST_STATE_TRANSITIONS] req0_active_in_req0 PASSED
[REQ_REQUEST_STATE_TRANSITIONS] req0_inactive_in_req0 PASSED
[REQ_REQUEST_STATE_TRANSITIONS] req1_active_in_req1 PASSED
[REQ_REQUEST_STATE_TRANSITIONS] req1_inactive_in_req1 PASSED
[REQ_REQUEST_STATE_TRANSITIONS] req2_active_in_req2 PASSED
[REQ_REQUEST_STATE_TRANSITIONS] req2_inactive_in_req2 PASSED
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e3_req_code_coverage_deepseek/2026-11-30_144158_6f57b7f/wishbonearb__seed0/iterations/iter_1/testbench.sv:168: [REQ_GRANT_MASTER          0] FAIL: grant not asserted within timeout
       Time: 736000  Scope: tb_wishboneArb.wait_for_grant
