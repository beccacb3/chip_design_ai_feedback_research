### Requirement Group `[REQ_WRITE]`
Requirement: A legal enabled write stores data and advances the write pointer; disabled writes retain the pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting REQ_WRITE tests for async_fifo
========================================
Running test_write_zero...
PASS: test_write_zero
Running test_write_nonzero...
PASS: test_write_nonzero
Running test_write_disabled...
PASS: test_write_disabled
Running test_write_last_address...
PASS: test_write_last_address
Running test_write_to_full...
                4860tb_REQ_WRITE.dut Error! afifo overflow!
