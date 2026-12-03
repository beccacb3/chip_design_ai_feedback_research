### Requirement Group `[REQ_READ_ADDRESS_CHANGE]`
Requirement: Changing the read address 'dpra' results in the corresponding data being available at 'dpo' without waiting for a clock edge.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDRESS_CHANGE.sv:55: FAIL: [REQ_READ_ADDRESS_CHANGE] final_verification: dpo = ff, expected = 6 at address 6
       Time: 561000 Scope: tb_REQ_READ_ADDRESS_CHANGE.check_read_address_change
