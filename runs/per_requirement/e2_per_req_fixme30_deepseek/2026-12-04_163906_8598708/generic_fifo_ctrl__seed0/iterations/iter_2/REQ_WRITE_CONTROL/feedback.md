### Requirement Group `[REQ_WRITE_CONTROL]`
Requirement: When the write reset is asserted (active low), the write pointer must be cleared to zero.
This ensures the FIFO write side starts from a known state. When write enable is asserted and the FIFO is not full, the write pointer must increment by one
on the rising edge of the write clock. This advances the write position for the next write operation. The memory write address must be driven by the current write pointer, providing the address
where the next write operation will store data. The memory write enable must be asserted only when write enable is asserted and the FIFO
is not full. This prevents writing to a full FIFO.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write reset...
Testing accepted write...
Testing blocked write when full...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_CONTROL.sv:122: FAIL: [REQ_WRITE_CONTROL] Write address should not change when FIFO is full. Expected 3, got 8
       Time: 126000 Scope: tb_REQ_WRITE_CONTROL.check_blocked_full_write
