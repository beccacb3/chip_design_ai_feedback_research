### Requirement Group `[REQ_READ_ADDR_GENERATION]`
Requirement: When the current position is within the read address generation area 
(hc < 400 && vc < 480), read_addr is calculated as hc/10 + (vc/10)*48 
and vid_data is set to 12'd10. Otherwise, read_addr is set to 0 and 
vid_data is set to 12'b101010101010.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/vga_controller__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:69: FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=0, vc=0: expected 12'd10, got R=10 G=0 B=0
       Time: 71000 Scope: tb_REQ_READ_ADDR_GENERATION.check_read_addr
