### Requirement Group `[REQ_WRITE_CONTROL]`
Requirement: When the write reset is asserted (active low), the write pointer must be cleared to zero.
This ensures the FIFO write side starts from a known state. When write enable is asserted and the FIFO is not full, the write pointer must increment by one
on the rising edge of the write clock. This advances the write position for the next write operation. The memory write address must be driven by the current write pointer, providing the address
where the next write operation will store data. The memory write enable must be asserted only when write enable is asserted and the FIFO
is not full. This prevents writing to a full FIFO.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Checking write_reset scenario...
write_reset scenario PASSED
Checking accepted_write scenario...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_CONTROL.sv:141: FAIL: [REQ_WRITE_CONTROL] accepted_write: mem_waddr mismatch. Expected  0, got  1
       Time: 356000 Scope: tb_REQ_WRITE_CONTROL.do_write_check
