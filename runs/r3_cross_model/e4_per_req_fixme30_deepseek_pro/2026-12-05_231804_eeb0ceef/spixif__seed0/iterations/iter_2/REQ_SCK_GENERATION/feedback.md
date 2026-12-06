### Requirement Group `[REQ_SCK_GENERATION]`
Requirement: The SPI clock SCK is generated based on the configured mode and rate. SCK is set to the idle level (SCK_Lvl) or inverted level (SCK_Inv) when reset by Rst_SCK, and toggles on each CE_SCK event. The clock enable for the output shift register CE_OSR is derived from SCK and the inversion flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
[REQ_SCK_GENERATION] Test 1: SCK idle level check
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_SCK_GENERATION.sv:81: FAIL: [REQ_SCK_GENERATION] SCK idle level mismatch. Mode=01, Expected=0, Got=1
       Time: 1065000 Scope: tb_REQ_SCK_GENERATION.check_sck_idle_level
