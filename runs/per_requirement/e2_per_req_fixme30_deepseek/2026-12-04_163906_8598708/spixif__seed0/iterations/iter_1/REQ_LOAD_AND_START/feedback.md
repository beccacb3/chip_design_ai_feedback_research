### Requirement Group `[REQ_LOAD_AND_START]`
Requirement: When DAV is asserted and the module is not currently in a transfer (SS high), the load signal Ld is asserted. This causes the transmit data TD to be loaded into the output shift register OSR, the slave select SS to be asserted (low), and the read enable RdEn to capture the direction bit TD[8]. The bit counter is reset to 7.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_LOAD_AND_START.sv:63: FAIL: [REQ_LOAD_AND_START] new_data_available: SS should be high when idle, got 0
       Time: 16000 Scope: tb_REQ_LOAD_AND_START.check_idle
