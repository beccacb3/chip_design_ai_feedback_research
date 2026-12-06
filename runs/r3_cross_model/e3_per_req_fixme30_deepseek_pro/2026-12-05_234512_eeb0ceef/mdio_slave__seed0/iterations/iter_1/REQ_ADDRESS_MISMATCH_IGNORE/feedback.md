### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Simulation timed out.
