### Requirement Group `[REQ_WRITE_CONTROL]`
Requirement: When the write reset is asserted (active low), the write pointer must be cleared to zero.
This ensures the FIFO write side starts from a known state. When write enable is asserted and the FIFO is not full, the write pointer must increment by one
on the rising edge of the write clock. This advances the write position for the next write operation. The memory write address must be driven by the current write pointer, providing the address
where the next write operation will store data. The memory write enable must be asserted only when write enable is asserted and the FIFO
is not full. This prevents writing to a full FIFO.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_WRITE_CONTROL tests...
  Testing write_reset...
  [CHECK] write_reset: PASS
  Testing accepted_write...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_CONTROL.sv:88: FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted when wen=1 and not full
       Time: 31000 Scope: tb_REQ_WRITE_CONTROL.do_write_check
