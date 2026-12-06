### Requirement Group `[REQ_BUSY_READING_STATE]`
Requirement: The busy reading flag is set when a valid read request is output (valid high, write low),
indicating the module is handling a read transaction. It is cleared when read data
becomes valid, indicating the read transaction is complete.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting busy_reading_set test...
busy_reading_set: observed valid read request accepted.
Starting busy_reading_clear test...
busy_reading_clear: observed i_rdata_valid asserted.
Starting additional busy_reading re-set test...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_BUSY_READING_STATE.sv:171: FAIL: [REQ_BUSY_READING_STATE] busy_reading re-set: Expected o_valid && !o_write && i_accepted, got o_valid=0 o_write=0 i_accepted=1
       Time: 115000 Scope: tb_REQ_BUSY_READING_STATE
