### Requirement Group `[REQ_RESET_ON_START_STOP]`
Requirement: On a start or stop condition, the FSM is reset to idle, the SDA output is
released (sda_o set to 1), and the bit counter load signal is asserted.
This ensures the device is ready for a new transaction.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
Testing start condition reset...
Note: DUT still in idle state after partial address
Start condition reset check passed
Testing stop condition reset...
Note: DUT still in idle state after partial address
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:114: FAIL: [REQ_RESET_ON_START_STOP] ld not asserted after stop condition. ld = 0
       Time: 215000 Scope: tb_REQ_RESET_ON_START_STOP.check_stop_reset
