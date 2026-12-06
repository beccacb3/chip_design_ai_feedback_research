### Requirement Group `[REQ_READ_CONTROL]`
Requirement: When the read reset is asserted (active low), the read pointer must be cleared to zero.
This ensures the FIFO read side starts from a known state. The read pointer must be updated to the next read pointer value on the rising edge of the read clock.
The next read pointer is determined combinationally based on read enable and FIFO non-empty condition. The next read pointer defaults to the current read pointer when read enable is not asserted
or when the FIFO is empty. This prevents unintended read pointer advancement. When read enable is asserted and the FIFO is not empty, the next read pointer must be the current
read pointer incremented by one. This advances the read position for the next read operation. When early read is disabled, the memory read address must be driven by the current read pointer,
providing the address for the current read operation. When early read is disabled, the memory read enable must be driven directly by the read enable
signal, controlling when reads occur.

### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_CONTROL.sv:80: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_CONTROL.sv:92: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_CONTROL.sv:106: syntax error
