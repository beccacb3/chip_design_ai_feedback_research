### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:42: warning: task definition for "drive_preamble" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:52: warning: task definition for "drive_sof" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:166: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:224: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:224: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:224: Syntax in assignment statement l-value.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:237: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:238: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:242: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:242: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:243: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:253: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:257: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:257: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:258: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:266: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:270: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:270: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:271: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:279: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:280: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:280: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:280: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:281: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:281: error: Invalid module instantiation
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:287: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:288: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:290: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:290: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:291: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:299: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:300: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:300: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:300: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:301: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:301: error: Invalid module instantiation
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:306: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:307: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:309: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:309: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:310: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:318: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:319: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:319: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:319: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:320: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:320: error: Invalid module instantiation
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:325: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:326: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:328: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:328: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:329: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:337: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:341: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:341: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:342: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:350: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:354: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:354: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:355: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:363: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:367: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:367: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:368: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:374: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:375: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:375: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:375: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:376: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:376: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:376: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:379: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:379: error: Invalid module instantiation
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:388: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:388: error: Invalid module instantiation
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:389: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:392: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:393: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:395: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:395: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:396: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:399: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:400: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:400: error: invalid module item.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:401: syntax error
I give up.
