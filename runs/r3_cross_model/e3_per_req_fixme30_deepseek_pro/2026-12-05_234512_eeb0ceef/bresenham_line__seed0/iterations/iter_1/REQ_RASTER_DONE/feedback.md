### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:65: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:128: warning: task definition for "read_one_pixel" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:142: warning: task definition for "drain_line_no_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:166: sorry: break statements not supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:161: warning: task definition for "drain_line_with_read" has an empty port declaration list!
