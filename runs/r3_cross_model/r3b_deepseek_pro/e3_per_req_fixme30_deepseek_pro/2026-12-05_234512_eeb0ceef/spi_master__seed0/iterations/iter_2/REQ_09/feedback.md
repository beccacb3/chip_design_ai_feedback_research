### Requirement Group `[REQ_09]`
Requirement: On word completion, the producer flag toggles only if no previous character is pending. A read event acknowledges a pending character by toggling the consumer flag.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Producer flag toggles on word completion with no pending character
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:185: FAIL: [REQ_09] charreceived did not toggle on first word completion
       Time: 405000 Scope: tb_REQ_09.$unm_blk_27
