### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When RST is asserted high, the CRC register is asynchronously cleared to 0.
This reset takes priority over any enable or data processing behavior and
establishes the initial state for a new CRC computation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reset_asserted...
Testing reset_asserted_with_enable...
Testing reset_asserted_with_bitval...
Testing reset_asserted_with_enable_and_bitval...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:115: FAIL: [REQ_ASYNC_RESET] CRC not cleared after reset deassertion (with enable and bitval): 0001001
       Time: 166000 Scope: tb_REQ_ASYNC_RESET
