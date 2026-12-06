### Requirement Group `[REQ_RESET_ON_START_STOP]`
Requirement: On a start or stop condition, the FSM is reset to idle, the SDA output is
released (sda_o set to 1), and the bit counter load signal is asserted.
This ensures the device is ready for a new transaction.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RESET_ON_START_STOP tests...
Testing start condition reset...
DEBUG i2c_slave; start condition detected at               110000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:83: FAIL: [REQ_RESET_ON_START_STOP] start_reset: bit_cnt not reset, bit_cnt = x
       Time: 160000 Scope: tb_REQ_RESET_ON_START_STOP.check_reset_behavior
