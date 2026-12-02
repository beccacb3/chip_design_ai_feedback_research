### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Time=0 rst=1 clr=0 we=0 re=0 din=00 dout=xx full=x empty=x wp=x rp=x gb=x
Time=20000 rst=0 clr=0 we=0 re=0 din=00 dout=xx full=x empty=x wp=x rp=x gb=x
Time=21000 rst=0 clr=0 we=0 re=0 din=00 dout=xx full=x empty=x wp=0 rp=0 gb=x
Time=26000 rst=0 clr=0 we=0 re=0 din=00 dout=xx full=0 empty=1 wp=0 rp=0 gb=0
Time=30000 rst=1 clr=0 we=0 re=0 din=00 dout=xx full=0 empty=1 wp=0 rp=0 gb=0
Time=40000 rst=1 clr=0 we=1 re=0 din=a5 dout=xx full=0 empty=1 wp=0 rp=0 gb=0
Time=46000 rst=1 clr=0 we=1 re=0 din=a5 dout=a5 full=0 empty=0 wp=1 rp=0 gb=0
Time=50000 rst=1 clr=0 we=0 re=0 din=a5 dout=a5 full=0 empty=0 wp=1 rp=0 gb=0
Time=60000 rst=1 clr=0 we=0 re=1 din=a5 dout=a5 full=0 empty=0 wp=1 rp=0 gb=0
Time=66000 rst=1 clr=0 we=0 re=1 din=a5 dout=xx full=0 empty=1 wp=1 rp=1 gb=0
Time=70000: dout mismatch. Expected=a5, Got=xx
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e1_monolithic_deepseek/2026-11-30_131740_6f57b7f/fifo4__seed0/iterations/iter_3/testbench.sv:49: FAIL: dout mismatch in ead back element
       Time: 70000  Scope: tb_fifo4.check_state
Time=70000 rst=1 clr=0 we=0 re=0 din=a5 dout=xx full=0 empty=1 wp=1 rp=1 gb=0
