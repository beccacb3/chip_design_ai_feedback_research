### Requirement Group `[REQ_STEP_DELTA_LOOKUP]`
Requirement: The step delta is determined by the lower three bits of the ADPCM input. Codes 0 through 3 produce a signed delta of -1, encoded as 5'd31. Codes 4 through 7 produce positive deltas of 2, 4, 6 and 8 respectively.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_DELTA_LOOKUP.sv:248: FAIL: [REQ_STEP_DELTA_LOOKUP] outSamp mismatch for code 0: expected 32768, got 1042
       Time: 110000 Scope: tb_REQ_STEP_DELTA_LOOKUP.check_step_delta
