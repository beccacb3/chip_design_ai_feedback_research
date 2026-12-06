### Requirement Group `[REQ_DATA_SHIFT_OUT]`
Requirement: The output shift register OSR shifts out data on the MOSI line. On each CE_OSR event, OSR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The MOSI output is driven from the appropriate bit of OSR while SS is asserted (low).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_lsb_first_shift...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:140: FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: Initial OSR mismatch. Expected 10010110, got 00000000
       Time: 155000 Scope: tb_REQ_DATA_SHIFT_OUT.test_lsb_first_shift
