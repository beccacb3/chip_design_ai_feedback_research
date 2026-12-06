### Requirement Group `[REQ_SCK_GENERATION]`
Requirement: The SPI clock SCK is generated based on the configured mode and rate. SCK is set to the idle level (SCK_Lvl) or inverted level (SCK_Inv) when reset by Rst_SCK, and toggles on each CE_SCK event. The clock enable for the output shift register CE_OSR is derived from SCK and the inversion flag.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_SCK_GENERATION.sv:68: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_SCK_GENERATION.sv:154: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_SCK_GENERATION.sv:333: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_SCK_GENERATION.sv:333: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_SCK_GENERATION.sv:334: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_SCK_GENERATION.sv:334: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_SCK_GENERATION.sv:343: sorry: break statements not supported.
