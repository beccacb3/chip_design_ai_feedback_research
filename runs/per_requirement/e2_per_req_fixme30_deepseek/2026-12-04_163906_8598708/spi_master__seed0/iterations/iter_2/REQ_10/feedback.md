### Requirement Group `[REQ_10]`
Requirement: The data output port drives the output buffer when read is asserted, otherwise it is high-impedance.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_10.sv:129: FAIL: [REQ_10] Read active: data port mismatch. Expected a5, got 00
       Time: 60000 Scope: tb_REQ_10.test_read_active
