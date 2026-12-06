### Requirement Group `[REQ_CLOCK_ENABLE]`
Requirement: The clock enable signal controls whether the SDRAM responds to clock edges. When CKE is
high, the internal system clock is generated from the external clock. When CKE is low,
the internal system clock is disabled, pausing all synchronous operations. This
requirement verifies that the internal system clock follows the clock enable signal.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time      1080 ns ERROR: tRP violation during Auto Refresh
at time      1080 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1090 ns ERROR: tRC violation during Auto Refresh
at time      1090 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1100 ns ERROR: tRC violation during Auto Refresh
at time      1100 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1110 ns ERROR: tRC violation during Auto Refresh
at time      1110 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1120 ns ERROR: tRC violation during Auto Refresh
at time      1120 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1130 ns ERROR: tRC violation during Auto Refresh
at time      1130 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1140 ns ERROR: tRC violation during Auto Refresh
at time      1140 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1150 ns ERROR: tRC violation during Auto Refresh
at time      1150 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1160 ns ERROR: tRC violation during Auto Refresh
at time      1160 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1170 ns ERROR: tRC violation during Auto Refresh
at time      1170 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1180 ns ERROR: tRC violation during Auto Refresh
at time      1180 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1190 ns ERROR: tRC violation during Auto Refresh
at time      1190 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1200 ns ERROR: tRC violation during Auto Refresh
at time      1200 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1210 ns ERROR: tRC violation during Auto Refresh
at time      1210 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1220 ns ERROR: tRC violation during Auto Refresh
at time      1220 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1230 ns ERROR: tRC violation during Auto Refresh
at time      1230 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1240 ns ERROR: tRC violation during Auto Refresh
at time      1240 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1250 ns ERROR: tRC violation during Auto Refresh
at time      1250 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1260 ns ERROR: all banks must be Precharge before Load Mode Register
at time      1260 ns ERROR: tRC violation during Load Mode Register
at time      1270 ns ERROR: all banks must be Precharge before Load Mode Register
at time      1270 ns ERROR: tRC violation during Load Mode Register
at time      1270 ns ERROR: tMRD violation during Load Mode Register
TEST: external_clock_high_enabled
at time      1280 ns ERROR: all banks must be Precharge before Load Mode Register
at time      1280 ns ERROR: tRC violation during Load Mode Register
at time      1280 ns ERROR: tMRD violation during Load Mode Register
at time      1290 ns ERROR: tMRD violation during Activate bank = 0
at time      1290 ns ERROR: tRC violation during Activate bank = 0
at time      1300 ns ERROR: Bank 0 is not Precharged.
at time      1300 ns ERROR: tRC violation during Activate bank = 0
at time      1310 ns ERROR: Bank 0 is not Precharged.
at time      1310 ns ERROR: tRC violation during Activate bank = 0
at time      1350 ns ERROR: tWR violation during Precharge bank 0
at time      1380 ns ERROR: tRP violation during Activate bank 0
at time      1390 ns ERROR: Bank 0 is not Precharged.
at time      1400 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_ENABLE.sv:207: FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Read data mismatch. Expected a5a5, got zzzz
       Time: 1430000 Scope: tb_REQ_CLOCK_ENABLE.$unm_blk_140
