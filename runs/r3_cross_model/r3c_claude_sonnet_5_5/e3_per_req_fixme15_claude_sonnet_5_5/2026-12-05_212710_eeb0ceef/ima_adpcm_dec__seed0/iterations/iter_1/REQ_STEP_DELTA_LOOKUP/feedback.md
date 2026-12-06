### Requirement Group `[REQ_STEP_DELTA_LOOKUP]`
Requirement: The step delta is determined by the lower three bits of the ADPCM input. Codes 0 through 3 produce a signed delta of -1, encoded as 5'd31. Codes 4 through 7 produce positive deltas of 2, 4, 6 and 8 respectively.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_DELTA_LOOKUP.sv:76: FAIL: [REQ_STEP_DELTA_LOOKUP] code 4 got 32767 exp 387
       Time: 120000 Scope: tb_REQ_STEP_DELTA_LOOKUP.decode
