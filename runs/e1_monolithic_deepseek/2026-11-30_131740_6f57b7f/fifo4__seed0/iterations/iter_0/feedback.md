### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Time=0 rst=1 clr=0 we=0 re=0 din=00 dout=xx full=x empty=x wp=x rp=x gb=x
Time=20000 rst=0 clr=0 we=0 re=0 din=00 dout=xx full=x empty=x wp=x rp=x gb=x
Time=21000 rst=0 clr=0 we=0 re=0 din=00 dout=xx full=x empty=x wp=0 rp=0 gb=x
Time=26000: dout mismatch. Expected=0, Got=xx
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e1_monolithic_deepseek/2026-11-30_131740_6f57b7f/fifo4__seed0/iterations/iter_0/testbench.sv:48: FAIL: dout mismatch in Reset state
       Time: 26000  Scope: tb_fifo4.check_state
Time=26000 rst=1 clr=0 we=0 re=0 din=00 dout=xx full=0 empty=1 wp=0 rp=0 gb=0
