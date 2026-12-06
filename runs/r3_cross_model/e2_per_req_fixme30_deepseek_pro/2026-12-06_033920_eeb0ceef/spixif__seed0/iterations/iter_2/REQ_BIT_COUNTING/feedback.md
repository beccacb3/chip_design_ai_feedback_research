### Requirement Group `[REQ_BIT_COUNTING]`
Requirement: The bit counter BitCnt tracks the progress of the SPI transfer. It is reset to 7 when a new transfer starts (Ld) or when the terminal count is reached. It decrements on each CE_BitCnt event. The terminal count TC_BitCnt is asserted when the counter reaches zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Simulation timed out.
