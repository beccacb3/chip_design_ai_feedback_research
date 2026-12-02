### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: [REQ_RESET] Reset test
PASS: [REQ_RESET] Reset with pending write
PASS: [REQ_RESET] Reset with SR write
PASS: [REQ_DEST_REGISTER_WRITE] Word writes to all registers
PASS: [REQ_DEST_REGISTER_WRITE] Byte writes to all registers
PASS: [REQ_DEST_REGISTER_WRITE] Byte write upper byte zeroing
PASS: [REQ_DEST_REGISTER_WRITE] SP bit 0 masking
PASS: [REQ_STACK_POINTER_WRITE] SP write
PASS: [REQ_STACK_POINTER_WRITE] SP odd value masking
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e2_requirement_groups_deepseek/2026-11-30_135831_6f57b7f/omsp_register_file__seed0/iterations/iter_1/testbench.sv:373: [REQ_STACK_POINTER_WRITE] SP write with increment failed
       Time: 411000  Scope: tb_omsp_register_file
