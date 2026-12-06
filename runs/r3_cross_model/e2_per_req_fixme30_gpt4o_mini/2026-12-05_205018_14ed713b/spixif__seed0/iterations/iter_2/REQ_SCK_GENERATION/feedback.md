### Requirement Group `[REQ_SCK_GENERATION]`
Requirement: The SPI clock SCK is generated based on the configured mode and rate. SCK is set to the idle level (SCK_Lvl) or inverted level (SCK_Inv) when reset by Rst_SCK, and toggles on each CE_SCK event. The clock enable for the output shift register CE_OSR is derived from SCK and the inversion flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Simulation timed out.
