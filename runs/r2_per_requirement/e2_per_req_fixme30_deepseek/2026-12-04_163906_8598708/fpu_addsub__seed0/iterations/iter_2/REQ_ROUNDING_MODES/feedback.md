### Requirement Group `[REQ_ROUNDING_MODES]`
Requirement: When the enable signal is asserted, the module must apply the rounding mode specified by the
rmode input. The supported modes are round-to-nearest-even (00), round-toward-zero (01),
round-toward-positive-infinity (10), and round-toward-negative-infinity (11). The rounding
logic must be applied to the sum or diff result based on the operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
vvp: vthread.cc:3758: bool of_JOIN_DETACH(vthread_t, vvp_code_t): Assertion `child->wt_context==0 || thr->wt_context!=child->wt_context' failed.
