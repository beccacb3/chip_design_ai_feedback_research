### Requirement Group `[REQ_BUSY_READING_STATE]`
Requirement: The busy reading flag is set when a valid read request is output (valid high, write low),
indicating the module is handling a read transaction. It is cleared when read data
becomes valid, indicating the read transaction is complete.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting busy_reading_set test...
busy_reading_set: busy_reading set observed (o_valid && !o_write && i_accepted)
busy_reading_set: busy_reading clear observed (i_rdata_valid asserted)
Starting busy_reading_clear test (second read transaction)...
busy_reading_clear: busy_reading set observed (o_valid && !o_write && i_accepted)
busy_reading_clear: busy_reading clear observed (i_rdata_valid asserted)
busy_reading re-set verified by second read transaction.
Starting corner case: write request does not set busy_reading...
Write request accepted, busy_reading correctly not set (o_write=1).
Starting corner case: spurious rdata_valid when not busy_reading...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_BUSY_READING_STATE.sv:247: FAIL: [REQ_BUSY_READING_STATE] Spurious rdata_valid caused unexpected output: o_ack=0 o_valid=1
       Time: 235000 Scope: tb_REQ_BUSY_READING_STATE
