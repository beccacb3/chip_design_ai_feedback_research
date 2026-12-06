### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_BURST_TERMINATE tests...
Running test_burst_terminate_cas_latency_2...
at time      2025 ns ERROR: tRP violation during Auto Refresh
at time      2025 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2035 ns ERROR: tRC violation during Auto Refresh
at time      2035 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2045 ns ERROR: tRC violation during Auto Refresh
at time      2045 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2055 ns ERROR: tRC violation during Auto Refresh
at time      2055 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2065 ns ERROR: tRC violation during Auto Refresh
at time      2065 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2075 ns ERROR: tRC violation during Auto Refresh
at time      2075 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2085 ns ERROR: tRC violation during Auto Refresh
at time      2085 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2095 ns ERROR: tRC violation during Auto Refresh
at time      2095 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2105 ns ERROR: tRC violation during Auto Refresh
at time      2105 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2115 ns ERROR: tRC violation during Auto Refresh
at time      2115 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: tRC violation during Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2135 ns ERROR: tRC violation during Auto Refresh
at time      2135 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2145 ns ERROR: tRC violation during Auto Refresh
at time      2145 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2155 ns ERROR: tRC violation during Auto Refresh
at time      2155 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2165 ns ERROR: tRC violation during Auto Refresh
at time      2165 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2175 ns ERROR: tRC violation during Auto Refresh
at time      2175 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2185 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2185 ns ERROR: tRC violation during Load Mode Register
at time      2195 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2195 ns ERROR: tRC violation during Load Mode Register
at time      2195 ns ERROR: tMRD violation during Load Mode Register
at time      2205 ns ERROR: tMRD violation during Activate bank = 0
at time      2205 ns ERROR: tRC violation during Activate bank = 0
at time      2215 ns ERROR: Bank 0 is not Precharged.
at time      2215 ns ERROR: tRC violation during Activate bank = 0
at time      2265 ns ERROR: tWR violation during Precharge bank 0
at time      2285 ns ERROR: tRP violation during Activate bank 0
at time      2295 ns ERROR: Bank 0 is not Precharged.
PASS: burst_terminate_cas_latency_2
Running test_burst_terminate_cas_latency_3...
at time      4350 ns ERROR: tRP violation during Auto Refresh
at time      4350 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4360 ns ERROR: tRC violation during Auto Refresh
at time      4360 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4370 ns ERROR: tRC violation during Auto Refresh
at time      4370 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4380 ns ERROR: tRC violation during Auto Refresh
at time      4380 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4390 ns ERROR: tRC violation during Auto Refresh
at time      4390 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4400 ns ERROR: tRC violation during Auto Refresh
at time      4400 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4410 ns ERROR: tRC violation during Auto Refresh
at time      4410 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4420 ns ERROR: tRC violation during Auto Refresh
at time      4420 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4430 ns ERROR: tRC violation during Auto Refresh
at time      4430 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4440 ns ERROR: tRC violation during Auto Refresh
at time      4440 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4450 ns ERROR: tRC violation during Auto Refresh
at time      4450 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4460 ns ERROR: tRC violation during Auto Refresh
at time      4460 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4470 ns ERROR: tRC violation during Auto Refresh
at time      4470 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4480 ns ERROR: tRC violation during Auto Refresh
at time      4480 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4490 ns ERROR: tRC violation during Auto Refresh
at time      4490 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4500 ns ERROR: tRC violation during Auto Refresh
at time      4500 ns ERROR: All banks must be Precharge before Auto Refresh
at time      4510 ns ERROR: all banks must be Precharge before Load Mode Register
at time      4510 ns ERROR: tRC violation during Load Mode Register
at time      4520 ns ERROR: all banks must be Precharge before Load Mode Register
at time      4520 ns ERROR: tRC violation during Load Mode Register
at time      4520 ns ERROR: tMRD violation during Load Mode Register
at time      4530 ns ERROR: tMRD violation during Activate bank = 0
at time      4530 ns ERROR: tRC violation during Activate bank = 0
at time      4540 ns ERROR: Bank 0 is not Precharged.
at time      4540 ns ERROR: tRC violation during Activate bank = 0
at time      4590 ns ERROR: tWR violation during Precharge bank 0
at time      4610 ns ERROR: tRP violation during Activate bank 0
at time      4620 ns ERROR: Bank 0 is not Precharged.
PASS: burst_terminate_cas_latency_3
Running test_terminate_active_read...
at time      6685 ns ERROR: tRP violation during Auto Refresh
at time      6685 ns ERROR: All banks must be Precharge before Auto Refresh
at time      6695 ns ERROR: tRC violation during Auto Refresh
at time      6695 ns ERROR: All banks must be Precharge before Auto Refresh
at time      6705 ns ERROR: tRC violation during Auto Refresh
