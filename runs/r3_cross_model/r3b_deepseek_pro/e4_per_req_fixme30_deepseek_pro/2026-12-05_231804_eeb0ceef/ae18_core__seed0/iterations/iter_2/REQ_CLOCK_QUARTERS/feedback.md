### Requirement Group `[REQ_CLOCK_QUARTERS]`
Requirement: The core generates four clock quarters (Q0-Q3) for sequencing operations. The quarter counter advances when the Wishbone buses are synchronized and the core is not in sleep mode. The quarter clock is used to enable different pipeline stages.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting REQ_CLOCK_QUARTERS tests
========================================
Test 1: quarter_advance_enabled - Verify quarter advances normally
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:200: FAIL: [REQ_CLOCK_QUARTERS] quarter_advance_enabled: Too few instruction fetches observed: 0
       Time: 2145000 Scope: tb_REQ_CLOCK_QUARTERS.$unm_blk_83
