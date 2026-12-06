### Requirement Group `[REQ_DATA_SHIFT_OUT]`
Requirement: The output shift register OSR shifts out data on the MOSI line. On each CE_OSR event, OSR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The MOSI output is driven from the appropriate bit of OSR while SS is asserted (low).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_DATA_SHIFT_OUT tests...
  Testing LSB-first shift...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:237: FAIL: [REQ_DATA_SHIFT_OUT] Testbench timeout
       Time: 100000000 Scope: tb_REQ_DATA_SHIFT_OUT
