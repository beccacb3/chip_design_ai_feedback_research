### Requirement Group `[REQ_CLOCK_QUARTERS]`
Requirement: The core generates four clock quarters (Q0-Q3) for sequencing operations. The quarter counter advances when the Wishbone buses are synchronized and the core is not in sleep mode. The quarter clock is used to enable different pipeline stages.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing quarter_advance_enabled...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:83: FAIL: [REQ_CLOCK_QUARTERS] quarter_advance_enabled: Quarter not advanced to 1, got 0
       Time: 36000 Scope: tb_REQ_CLOCK_QUARTERS.check_quarter_advance
