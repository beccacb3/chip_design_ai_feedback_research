### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Reset behavior passed
Test 2: Reset with master0 request passed
Test 3: Reset with master1 request passed
Test 4: Reset with master2 request passed
Test 5: req0 active in REQ_0 passed
Test 6: req0 inactive in REQ_0 passed
Test 7: req1 active in REQ_1 passed
Test 8: req1 inactive in REQ_1 passed
Test 9: req2 active in REQ_2 passed
Test 10: req2 inactive in REQ_2 passed
FATAL: /work/runs/e3_req_code_coverage_deepseek/2026-12-01_063749_6028ece/wishbonearb__seed0/iterations/iter_1/testbench.sv:91: FAIL: Timeout waiting for grant to master 0
       Time: 710000 Scope: tb_wishboneArb.wait_for_grant
