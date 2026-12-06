### Requirement Group `[REQ_RESET]`
Requirement: Upon assertion of the synchronous reset signal, all internal state must be cleared to prepare the module for operation. 
This includes clearing the physical address shift register, register address shift register, data output shift register, 
data input register, and the frame counter. The state machine must return to the idle/wait state, the MDIO output 
driver must be disabled (high-impedance), and all internal enable signals must be deasserted.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:42: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:26: error: Unresolved net/uwire mdio cannot have multiple drivers.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:26: error: Inout port expression must support continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:26:      : Port 3 (mdio) of mdio_slave is connected to mdio
2 error(s) during elaboration.
