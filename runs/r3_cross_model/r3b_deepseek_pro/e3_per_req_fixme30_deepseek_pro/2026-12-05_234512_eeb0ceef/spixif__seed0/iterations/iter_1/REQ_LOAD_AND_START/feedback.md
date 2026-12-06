### Requirement Group `[REQ_LOAD_AND_START]`
Requirement: When DAV is asserted and the module is not currently in a transfer (SS high), the load signal Ld is asserted. This causes the transmit data TD to be loaded into the output shift register OSR, the slave select SS to be asserted (low), and the read enable RdEn to capture the direction bit TD[8]. The bit counter is reset to 7.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: idle_without_data
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_LOAD_AND_START.sv:86: FAIL: [REQ_LOAD_AND_START] SS unexpectedly low during idle
       Time: 140000 Scope: tb_REQ_LOAD_AND_START.check_ss_high_for
