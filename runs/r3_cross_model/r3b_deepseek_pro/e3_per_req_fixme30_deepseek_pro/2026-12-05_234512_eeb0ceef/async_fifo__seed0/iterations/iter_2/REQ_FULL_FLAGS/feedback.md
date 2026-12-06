### Requirement Group `[REQ_FULL_FLAGS]`
Requirement: Indicate full and almost-full conditions according to occupancy and clear the flags as space becomes available.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: full_asserted - Filling FIFO to full
Test: full_deasserted - Reading to deassert full
Test: almost_full - Verifying afull assertion at DP-1
Test: not_almost_full - Verifying afull deassertion
Test: Corner case - Reset while full
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_FULL_FLAGS.sv:125: FAIL: [REQ_FULL_FLAGS] after_wr_reset: afull expected 0, got 1
       Time: 2805000 Scope: tb_REQ_FULL_FLAGS.check_afull
