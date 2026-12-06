### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Simulation timed out.
