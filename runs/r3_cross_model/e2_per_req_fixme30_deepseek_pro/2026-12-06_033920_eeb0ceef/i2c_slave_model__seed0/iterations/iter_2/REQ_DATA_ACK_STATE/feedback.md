### Requirement Group `[REQ_DATA_ACK_STATE]`
Requirement: In the data_ack state, the module handles the acknowledgment after a data
byte. For read operations, it checks the received bit to decide whether
to continue (state=data) or stop (state=idle). For write operations, it
transitions back to data state. The bit counter is reloaded.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; start condition detected at               250000
DEBUG i2c_slave; command byte received (write) at              1127000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a0 to address 00
DEBUG i2c_slave; stop condition detected at              3150000
DEBUG i2c_slave; start condition detected at              3250000
DEBUG i2c_slave; command byte received (write) at              4127000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; data block write a1 to address 01
DEBUG i2c_slave; stop condition detected at              6150000
DEBUG i2c_slave; start condition detected at              6250000
DEBUG i2c_slave; command byte received (write) at              7127000
DEBUG i2c_slave; address received. adr=02, ack=1
DEBUG i2c_slave; data block write a2 to address 02
DEBUG i2c_slave; stop condition detected at              9150000
DEBUG i2c_slave; start condition detected at              9250000
DEBUG i2c_slave; command byte received (write) at             10127000
DEBUG i2c_slave; address received. adr=03, ack=1
DEBUG i2c_slave; data block write a3 to address 03
DEBUG i2c_slave; stop condition detected at             12150000
TEST 1: write_continue - multiple write bytes
DEBUG i2c_slave; start condition detected at             12250000
DEBUG i2c_slave; command byte received (write) at             13127000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write 55 to address 00
DEBUG i2c_slave; data block write aa to address 01
DEBUG i2c_slave; data block write 33 to address 02
DEBUG i2c_slave; stop condition detected at             16950000
DEBUG i2c_slave; start condition detected at             17050000
DEBUG i2c_slave; command byte received (write) at             17927000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; start condition detected at             19000000
DEBUG i2c_slave; command byte received (read) at             19877000
DEBUG i2c_slave; data block read 55 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=55, [1]=aa, [2]=33
DEBUG i2c_slave; data block read aa from address 01 (2)
DEBUG i2c_slave; stop condition detected at             21000000
DEBUG i2c_slave; start condition detected at             21100000
DEBUG i2c_slave; command byte received (write) at             21977000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; start condition detected at             23050000
DEBUG i2c_slave; command byte received (read) at             23927000
DEBUG i2c_slave; data block read aa from address 01 (1)
DEBUG i2c_slave; memcheck [0]=55, [1]=aa, [2]=33
DEBUG i2c_slave; data block read 33 from address 02 (2)
DEBUG i2c_slave; stop condition detected at             25050000
DEBUG i2c_slave; start condition detected at             25150000
DEBUG i2c_slave; command byte received (write) at             26027000
DEBUG i2c_slave; address received. adr=02, ack=1
DEBUG i2c_slave; start condition detected at             27100000
DEBUG i2c_slave; command byte received (read) at             27977000
DEBUG i2c_slave; data block read 33 from address 02 (1)
DEBUG i2c_slave; memcheck [0]=55, [1]=aa, [2]=33
DEBUG i2c_slave; data block read a3 from address 03 (2)
DEBUG i2c_slave; stop condition detected at             29100000
TEST 1 PASSED
TEST 2: read_continue - multiple read bytes with ACK
DEBUG i2c_slave; start condition detected at             29200000
DEBUG i2c_slave; command byte received (write) at             30077000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write 11 to address 00
DEBUG i2c_slave; stop condition detected at             32100000
DEBUG i2c_slave; start condition detected at             32200000
DEBUG i2c_slave; command byte received (write) at             33077000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; data block write 22 to address 01
DEBUG i2c_slave; stop condition detected at             35100000
DEBUG i2c_slave; start condition detected at             35200000
DEBUG i2c_slave; command byte received (write) at             36077000
DEBUG i2c_slave; address received. adr=02, ack=1
DEBUG i2c_slave; data block write 33 to address 02
DEBUG i2c_slave; stop condition detected at             38100000
DEBUG i2c_slave; start condition detected at             38200000
DEBUG i2c_slave; command byte received (write) at             39077000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; start condition detected at             40150000
DEBUG i2c_slave; command byte received (read) at             41027000
DEBUG i2c_slave; data block read 11 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=11, [1]=22, [2]=33
DEBUG i2c_slave; data block read 22 from address 01 (2)
DEBUG i2c_slave; data block read 33 from address 02 (2)
DEBUG i2c_slave; data block read a3 from address 03 (2)
DEBUG i2c_slave; stop condition detected at             43950000
TEST 2 PASSED
TEST 3: read_stop - single read byte with NACK
DEBUG i2c_slave; start condition detected at             44050000
DEBUG i2c_slave; command byte received (write) at             44927000
DEBUG i2c_slave; address received. adr=03, ack=1
DEBUG i2c_slave; data block write cc to address 03
DEBUG i2c_slave; stop condition detected at             46950000
DEBUG i2c_slave; start condition detected at             47050000
DEBUG i2c_slave; command byte received (write) at             47927000
DEBUG i2c_slave; address received. adr=03, ack=1
DEBUG i2c_slave; start condition detected at             49000000
DEBUG i2c_slave; command byte received (read) at             49877000
DEBUG i2c_slave; data block read cc from address 03 (1)
DEBUG i2c_slave; memcheck [0]=11, [1]=22, [2]=33
DEBUG i2c_slave; data block read xx from address 04 (2)
DEBUG i2c_slave; stop condition detected at             51000000
