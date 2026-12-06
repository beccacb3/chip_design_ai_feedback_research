### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When RST is asserted high, the CRC register is asynchronously cleared to 0.
This reset takes priority over any enable or data processing behavior and
establishes the initial state for a new CRC computation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:17: FAIL: [REQ_ASYNC_RESET] could not load nonzero state
       Time: 40000 Scope: tb_REQ_ASYNC_RESET.load_state
