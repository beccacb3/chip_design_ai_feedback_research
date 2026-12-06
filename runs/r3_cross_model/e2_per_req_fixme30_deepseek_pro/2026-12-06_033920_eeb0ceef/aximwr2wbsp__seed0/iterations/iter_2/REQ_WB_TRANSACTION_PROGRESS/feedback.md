### Requirement Group `[REQ_WB_TRANSACTION_PROGRESS]`
Requirement: While a Wishbone transaction is in progress (stb asserted), the module
must monitor the Wishbone slave response. On ack, the torso pointer
advances. On stall, the strobe is held. When the neck pointer catches
up to the torso, the cycle is deasserted. The neck pointer advances
when the slave accepts the transfer (no stall) and there is data
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Simulation timed out.
