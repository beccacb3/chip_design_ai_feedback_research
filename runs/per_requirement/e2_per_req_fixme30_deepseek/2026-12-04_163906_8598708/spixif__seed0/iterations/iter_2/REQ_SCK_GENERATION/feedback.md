### Requirement Group `[REQ_SCK_GENERATION]`
Requirement: The SPI clock SCK is generated based on the configured mode and rate. SCK is set to the idle level (SCK_Lvl) or inverted level (SCK_Inv) when reset by Rst_SCK, and toggles on each CE_SCK event. The clock enable for the output shift register CE_OSR is derived from SCK and the inversion flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_SCK_GENERATION.sv:59: FAIL: [REQ_SCK_GENERATION] sck_idle_level: SCK idle level mismatch. Expected 0, got x
       Time: 40000 Scope: tb_REQ_SCK_GENERATION.check_sck_idle
