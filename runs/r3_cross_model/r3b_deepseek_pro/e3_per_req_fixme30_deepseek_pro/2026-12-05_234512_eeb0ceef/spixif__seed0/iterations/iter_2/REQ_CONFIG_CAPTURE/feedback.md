### Requirement Group `[REQ_CONFIG_CAPTURE]`
Requirement: While the slave select signal SS is deasserted (high), the module must capture the configuration inputs: LSB for data direction, Mode for clock polarity/phase, and Rate for the clock divider. These captured values are used during the subsequent SPI transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:61: FAIL: [REQ_CONFIG_CAPTURE] SS did not go high after reset within timeout
       Time: 1035000 Scope: tb_REQ_CONFIG_CAPTURE.apply_reset_and_wait_ss
