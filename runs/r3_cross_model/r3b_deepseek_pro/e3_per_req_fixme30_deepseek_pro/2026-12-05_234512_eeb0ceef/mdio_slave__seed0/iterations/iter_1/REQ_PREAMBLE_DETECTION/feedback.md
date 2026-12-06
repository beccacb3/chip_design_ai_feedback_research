### Requirement Group `[REQ_PREAMBLE_DETECTION]`
Requirement: The module must detect the MDIO frame preamble and start sequence. The preamble consists of 32 consecutive 1s on the 
MDIO line, followed by a start-of-frame pattern (01). The state machine tracks the preamble using the mdio_run register 
and the cnt_32 counter. The module must only proceed to the address phase after successfully detecting the complete 
preamble and start pattern.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:50: warning: task definition for "release_mdio" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:55: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:191: warning: task definition for "check_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:206: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:214: Syntax in assignment statement l-value.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:724: syntax error
I give up.
