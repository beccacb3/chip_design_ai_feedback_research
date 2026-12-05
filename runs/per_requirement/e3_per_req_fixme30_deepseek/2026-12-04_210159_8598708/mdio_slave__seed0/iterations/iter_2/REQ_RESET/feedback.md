### Requirement Group `[REQ_RESET]`
Requirement: Upon assertion of the synchronous reset signal, all internal state must be cleared to prepare the module for operation. 
This includes clearing the physical address shift register, register address shift register, data output shift register, 
data input register, and the frame counter. The state machine must return to the idle/wait state, the MDIO output 
driver must be disabled (high-impedance), and all internal enable signals must be deasserted.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:67: FAIL: [REQ_RESET] reset_active - mdio driver still enabled
       Time: 140000 Scope: tb_REQ_RESET.check_reset_state
