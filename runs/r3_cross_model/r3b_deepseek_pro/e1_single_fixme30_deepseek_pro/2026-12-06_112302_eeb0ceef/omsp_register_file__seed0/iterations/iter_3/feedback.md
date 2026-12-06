### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Reset test passed.
Test 1: GP register word write
Test 2: GP register byte write
Test 3: Stack pointer write
Test 4: Status register write
Test 5: Status register clear
Test 6: ALU status update
Test 7: Partial ALU status update
Test 8: Register increment (word)
Test 9: Register increment (byte)
Test 10: PC call operation
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/omsp_register_file__seed0/iterations/iter_3/testbench.sv:169: FAIL: pc_sw mismatch. Expected 0x1234, got 0x2000
       Time: 515000 Scope: tb_omsp_register_file.check_pc_sw
