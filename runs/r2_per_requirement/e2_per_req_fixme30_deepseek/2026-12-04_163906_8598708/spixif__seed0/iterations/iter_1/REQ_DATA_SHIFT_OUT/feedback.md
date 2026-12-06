### Requirement Group `[REQ_DATA_SHIFT_OUT]`
Requirement: The output shift register OSR shifts out data on the MOSI line. On each CE_OSR event, OSR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The MOSI output is driven from the appropriate bit of OSR while SS is asserted (low).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting LSB-first shift test
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:84: FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: MOSI mismatch at bit 0. Expected 1, got 0
       Time: 37000 Scope: tb_REQ_DATA_SHIFT_OUT.check_mosi_bit
