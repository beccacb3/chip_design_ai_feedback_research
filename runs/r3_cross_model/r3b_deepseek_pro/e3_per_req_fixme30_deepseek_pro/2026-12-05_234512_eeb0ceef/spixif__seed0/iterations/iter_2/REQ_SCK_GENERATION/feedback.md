### Requirement Group `[REQ_SCK_GENERATION]`
Requirement: The SPI clock SCK is generated based on the configured mode and rate. SCK is set to the idle level (SCK_Lvl) or inverted level (SCK_Inv) when reset by Rst_SCK, and toggles on each CE_SCK event. The clock enable for the output shift register CE_OSR is derived from SCK and the inversion flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Starting REQ_SCK_GENERATION tests ===
Test 1: SCK idle level verification
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_SCK_GENERATION.sv:90: FAIL: [REQ_SCK_GENERATION] Mode=00 idle check: SCK idle level mismatch. Expected 0, got z
       Time: 145000 Scope: tb_REQ_SCK_GENERATION.check_sck_idle_level
