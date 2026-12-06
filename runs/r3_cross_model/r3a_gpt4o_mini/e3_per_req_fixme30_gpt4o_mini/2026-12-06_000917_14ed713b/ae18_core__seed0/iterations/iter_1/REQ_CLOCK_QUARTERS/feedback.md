### Requirement Group `[REQ_CLOCK_QUARTERS]`
Requirement: The core generates four clock quarters (Q0-Q3) for sequencing operations. The quarter counter advances when the Wishbone buses are synchronized and the core is not in sleep mode. The quarter clock is used to enable different pipeline stages.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:106: FAIL: [REQ_CLOCK_QUARTERS] Quarter counter advanced during bus stall
       Time: 125000 Scope: tb_REQ_CLOCK_QUARTERS
