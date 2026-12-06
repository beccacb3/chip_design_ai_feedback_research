### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: burst_terminate_cas_latency_2
at time       225 ns ERROR: tRP violation during Auto Refresh
at time       225 ns ERROR: All banks must be Precharge before Auto Refresh
at time       235 ns ERROR: tRC violation during Auto Refresh
at time       235 ns ERROR: All banks must be Precharge before Auto Refresh
at time       245 ns ERROR: tRC violation during Auto Refresh
at time       245 ns ERROR: All banks must be Precharge before Auto Refresh
at time       255 ns ERROR: tRC violation during Auto Refresh
at time       255 ns ERROR: All banks must be Precharge before Auto Refresh
at time       265 ns ERROR: tRC violation during Auto Refresh
at time       265 ns ERROR: All banks must be Precharge before Auto Refresh
at time       275 ns ERROR: tRC violation during Auto Refresh
at time       275 ns ERROR: All banks must be Precharge before Auto Refresh
at time       285 ns ERROR: tRC violation during Auto Refresh
at time       285 ns ERROR: All banks must be Precharge before Auto Refresh
at time       295 ns ERROR: tRC violation during Auto Refresh
at time       295 ns ERROR: All banks must be Precharge before Auto Refresh
at time       305 ns ERROR: tRC violation during Auto Refresh
at time       305 ns ERROR: All banks must be Precharge before Auto Refresh
at time       315 ns ERROR: tRC violation during Auto Refresh
at time       315 ns ERROR: All banks must be Precharge before Auto Refresh
at time       325 ns ERROR: tRC violation during Auto Refresh
at time       325 ns ERROR: All banks must be Precharge before Auto Refresh
at time       335 ns ERROR: tRC violation during Auto Refresh
at time       335 ns ERROR: All banks must be Precharge before Auto Refresh
at time       345 ns ERROR: tRC violation during Auto Refresh
at time       345 ns ERROR: All banks must be Precharge before Auto Refresh
at time       355 ns ERROR: tRC violation during Auto Refresh
at time       355 ns ERROR: All banks must be Precharge before Auto Refresh
at time       365 ns ERROR: all banks must be Precharge before Load Mode Register
at time       365 ns ERROR: tRC violation during Load Mode Register
at time       375 ns ERROR: all banks must be Precharge before Load Mode Register
at time       375 ns ERROR: tRC violation during Load Mode Register
at time       375 ns ERROR: tMRD violation during Load Mode Register
at time       385 ns ERROR: tMRD violation during Activate bank = 0
at time       385 ns ERROR: tRC violation during Activate bank = 0
at time       395 ns ERROR: Bank 0 is not Precharged.
at time       395 ns ERROR: tRC violation during Activate bank = 0
PASS: burst_terminate_cas_latency_2
Running test: burst_terminate_cas_latency_3
at time       725 ns ERROR: tRP violation during Auto Refresh
at time       725 ns ERROR: All banks must be Precharge before Auto Refresh
at time       735 ns ERROR: tRC violation during Auto Refresh
at time       735 ns ERROR: All banks must be Precharge before Auto Refresh
at time       745 ns ERROR: tRC violation during Auto Refresh
at time       745 ns ERROR: All banks must be Precharge before Auto Refresh
at time       755 ns ERROR: tRC violation during Auto Refresh
at time       755 ns ERROR: All banks must be Precharge before Auto Refresh
at time       765 ns ERROR: tRC violation during Auto Refresh
at time       765 ns ERROR: All banks must be Precharge before Auto Refresh
at time       775 ns ERROR: tRC violation during Auto Refresh
at time       775 ns ERROR: All banks must be Precharge before Auto Refresh
at time       785 ns ERROR: tRC violation during Auto Refresh
at time       785 ns ERROR: All banks must be Precharge before Auto Refresh
at time       795 ns ERROR: tRC violation during Auto Refresh
at time       795 ns ERROR: All banks must be Precharge before Auto Refresh
at time       805 ns ERROR: tRC violation during Auto Refresh
at time       805 ns ERROR: All banks must be Precharge before Auto Refresh
at time       815 ns ERROR: tRC violation during Auto Refresh
at time       815 ns ERROR: All banks must be Precharge before Auto Refresh
at time       825 ns ERROR: tRC violation during Auto Refresh
at time       825 ns ERROR: All banks must be Precharge before Auto Refresh
at time       835 ns ERROR: tRC violation during Auto Refresh
at time       835 ns ERROR: All banks must be Precharge before Auto Refresh
at time       845 ns ERROR: tRC violation during Auto Refresh
at time       845 ns ERROR: All banks must be Precharge before Auto Refresh
at time       855 ns ERROR: tRC violation during Auto Refresh
at time       855 ns ERROR: All banks must be Precharge before Auto Refresh
at time       865 ns ERROR: all banks must be Precharge before Load Mode Register
at time       865 ns ERROR: tRC violation during Load Mode Register
at time       875 ns ERROR: all banks must be Precharge before Load Mode Register
at time       875 ns ERROR: tRC violation during Load Mode Register
at time       875 ns ERROR: tMRD violation during Load Mode Register
at time       885 ns ERROR: Bank 1 is not Precharged.
at time       885 ns ERROR: tMRD violation during Activate bank = 1
at time       885 ns ERROR: tRC violation during Activate bank = 1
at time       895 ns ERROR: Bank 1 is not Precharged.
at time       895 ns ERROR: tRC violation during Activate bank = 1
PASS: burst_terminate_cas_latency_3
Running test: terminate_active_read
at time      1235 ns ERROR: tRP violation during Auto Refresh
at time      1235 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1245 ns ERROR: tRC violation during Auto Refresh
at time      1245 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1255 ns ERROR: tRC violation during Auto Refresh
at time      1255 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1265 ns ERROR: tRC violation during Auto Refresh
at time      1265 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1275 ns ERROR: tRC violation during Auto Refresh
at time      1275 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1285 ns ERROR: tRC violation during Auto Refresh
at time      1285 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1295 ns ERROR: tRC violation during Auto Refresh
at time      1295 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1305 ns ERROR: tRC violation during Auto Refresh
at time      1305 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1315 ns ERROR: tRC violation during Auto Refresh
at time      1315 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1325 ns ERROR: tRC violation during Auto Refresh
