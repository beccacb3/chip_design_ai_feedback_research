### Requirement Group `[REQ_READ_ADDR_GENERATION]`
Requirement: When the current position is within the read address generation area 
(hc < 400 && vc < 480), read_addr is calculated as hc/10 + (vc/10)*48 
and vid_data is set to 12'd10. Otherwise, read_addr is set to 0 and 
vid_data is set to 12'b101010101010.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:219: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:219: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:220: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:220: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:221: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:221: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:293: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:293: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:294: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:294: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:295: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:295: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:296: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:297: Syntax in assignment statement l-value.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:320: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:320: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:322: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:322: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:324: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:324: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:330: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:331: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:332: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:332: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:334: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:334: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:336: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:337: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:341: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:341: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:342: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:373: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:373: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:375: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:376: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:382: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:382: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:383: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:384: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:387: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:387: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:388: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:389: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:392: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:393: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:398: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:398: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:399: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:399: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:402: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:402: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:404: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:404: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:405: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:407: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:407: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:416: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:416: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:418: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:418: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:420: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:421: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:424: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:424: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:425: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:426: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:428: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:428: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:429: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:430: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:433: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:434: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:436: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:436: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:437: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:437: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:438: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:438: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:440: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:440: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:441: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:443: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:443: error: Invalid module instantiation
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:448: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:448: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:449: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:449: error: invalid module item.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/vga_controller__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_ADDR_GENERATION.sv:450: syntax error
I give up.
