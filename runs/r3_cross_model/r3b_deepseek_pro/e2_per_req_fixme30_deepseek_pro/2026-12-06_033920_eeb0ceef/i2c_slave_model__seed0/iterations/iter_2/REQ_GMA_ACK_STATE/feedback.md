### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Test: gma_ack_active ===
DEBUG i2c_slave; stop condition detected at              2000000
DEBUG i2c_slave; start condition detected at              2500000
DEBUG i2c_slave; command byte received (write) at             11252000
DEBUG i2c_slave; address received. adr=02, ack=1
  [write_addr_02] State after gma_ack: 100 (expected data=3'b100)
  [write_addr_02] Bit counter after gma_ack: 7 (expected 7)
DEBUG i2c_slave; data block write aa to address 02
  [first_data_byte] State after data ACK: 100 (expected data=3'b100)
  [first_data_byte] Bit counter after data ACK: 7 (expected 7)
DEBUG i2c_slave; data block write 55 to address 03
  [second_data_byte] State after data ACK: 100 (expected data=3'b100)
  [second_data_byte] Bit counter after data ACK: 7 (expected 7)
DEBUG i2c_slave; stop condition detected at             42250000
=== Test: gma_ack_active with read operation ===
DEBUG i2c_slave; stop condition detected at             43500000
DEBUG i2c_slave; start condition detected at             44000000
DEBUG i2c_slave; command byte received (write) at             52752000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write de to address 00
DEBUG i2c_slave; stop condition detected at             72750000
DEBUG i2c_slave; stop condition detected at             75500000
DEBUG i2c_slave; start condition detected at             76000000
DEBUG i2c_slave; command byte received (write) at             84752000
DEBUG i2c_slave; address received. adr=00, ack=1
  [read_setup_addr_00] State after gma_ack: 100 (expected data=3'b100)
  [read_setup_addr_00] Bit counter after gma_ack: 7 (expected 7)
DEBUG i2c_slave; stop condition detected at             95500000
DEBUG i2c_slave; start condition detected at             96000000
DEBUG i2c_slave; command byte received (read) at            104752000
DEBUG i2c_slave; data block read de from address 00 (1)
DEBUG i2c_slave; memcheck [0]=de, [1]=xx, [2]=aa
DEBUG i2c_slave; data block read xx from address 01 (2)
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_GMA_ACK_STATE.sv:303: FAIL: [REQ_GMA_ACK_STATE] Read data mismatch. Expected 8'hDE, got 8'hZZ
       Time: 115500000 Scope: tb_REQ_GMA_ACK_STATE.$unm_blk_35
