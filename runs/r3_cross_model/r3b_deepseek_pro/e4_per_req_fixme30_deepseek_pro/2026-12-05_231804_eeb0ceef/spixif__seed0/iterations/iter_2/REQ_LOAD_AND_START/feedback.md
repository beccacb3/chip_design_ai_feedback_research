### Requirement Group `[REQ_LOAD_AND_START]`
Requirement: When DAV is asserted and the module is not currently in a transfer (SS high), the load signal Ld is asserted. This causes the transmit data TD to be loaded into the output shift register OSR, the slave select SS to be asserted (low), and the read enable RdEn to capture the direction bit TD[8]. The bit counter is reset to 7.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: new_data_available
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_LOAD_AND_START.sv:62: FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high after reset
       Time: 2145000 Scope: tb_REQ_LOAD_AND_START.apply_reset_and_wait_idle
