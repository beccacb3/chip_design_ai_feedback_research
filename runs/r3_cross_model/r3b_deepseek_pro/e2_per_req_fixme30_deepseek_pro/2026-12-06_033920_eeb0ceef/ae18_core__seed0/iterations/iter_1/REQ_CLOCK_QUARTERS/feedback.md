### Requirement Group `[REQ_CLOCK_QUARTERS]`
Requirement: The core generates four clock quarters (Q0-Q3) for sequencing operations. The quarter counter advances when the Wishbone buses are synchronized and the core is not in sleep mode. The quarter clock is used to enable different pipeline stages.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
[REQ_CLOCK_QUARTERS] Starting testbench
========================================
[REQ_CLOCK_QUARTERS] Checking quarter advance enabled...
[REQ_CLOCK_QUARTERS] Quarter advance enabled check passed
[REQ_CLOCK_QUARTERS] Checking quarter bus stall...
[REQ_CLOCK_QUARTERS] Quarter bus stall check passed
[REQ_CLOCK_QUARTERS] Checking quarter sleep stall...
[REQ_CLOCK_QUARTERS] Quarter sleep stall check passed
[REQ_CLOCK_QUARTERS] Checking quarter Q0...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:501: FAIL: [REQ_CLOCK_QUARTERS] wb_rst_o not asserted during reset
       Time: 635000 Scope: tb_REQ_CLOCK_QUARTERS
