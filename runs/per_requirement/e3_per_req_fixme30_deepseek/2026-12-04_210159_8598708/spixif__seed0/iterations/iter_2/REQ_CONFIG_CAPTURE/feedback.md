### Requirement Group `[REQ_CONFIG_CAPTURE]`
Requirement: While the slave select signal SS is deasserted (high), the module must capture the configuration inputs: LSB for data direction, Mode for clock polarity/phase, and Rate for the clock divider. These captured values are used during the subsequent SPI transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:96: FAIL: [REQ_CONFIG_CAPTURE] Transfer timeout - SS never deasserted
       Time: 10045000 Scope: tb_REQ_CONFIG_CAPTURE.wait_for_completion
