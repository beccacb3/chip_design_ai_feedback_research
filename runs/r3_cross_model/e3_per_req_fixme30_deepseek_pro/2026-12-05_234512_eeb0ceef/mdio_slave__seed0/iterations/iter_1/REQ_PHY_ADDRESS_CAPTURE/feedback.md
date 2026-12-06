### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:61: warning: task definition for "release_mdio" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:73: warning: task definition for "send_preamble" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:80: warning: task definition for "send_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:106: warning: task definition for "send_ta_write" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:112: warning: task definition for "send_ta_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:163: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:231: error: reg_dout is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:13:      : reg_dout is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:231: error: I give up on task port 3 expression: reg_dout
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:276: error: reg_dout is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:13:      : reg_dout is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:276: error: I give up on task port 3 expression: reg_dout
2 error(s) during elaboration.
