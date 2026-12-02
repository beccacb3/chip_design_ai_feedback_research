### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write to all memory locations
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                20000
DEBUG i2c_slave; command byte received (write) at               272000
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e1_monolithic_deepseek/2026-11-30_131740_6f57b7f/i2c_slave_model__seed0/iterations/iter_0/testbench.sv:100: FAIL: Expected ACK but got NACK
       Time: 330000  Scope: tb_i2c_slave_model.check_ack
