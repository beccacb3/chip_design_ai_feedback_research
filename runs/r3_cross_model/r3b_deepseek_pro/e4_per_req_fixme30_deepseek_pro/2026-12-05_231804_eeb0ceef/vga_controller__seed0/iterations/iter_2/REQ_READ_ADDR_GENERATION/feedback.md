### Requirement Group `[REQ_READ_ADDR_GENERATION]`
Requirement: When the current position is within the read address generation area 
(hc < 400 && vc < 480), read_addr is calculated as hc/10 + (vc/10)*48 
and vid_data is set to 12'd10. Otherwise, read_addr is set to 0 and 
vid_data is set to 12'b101010101010.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing read_addr_active and read_addr_inactive scenarios...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:227: FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at hc=5, vc=0. Expected 0, got 1
       Time: 430000 Scope: tb_REQ_READ_ADDR_GENERATION.check_outputs
