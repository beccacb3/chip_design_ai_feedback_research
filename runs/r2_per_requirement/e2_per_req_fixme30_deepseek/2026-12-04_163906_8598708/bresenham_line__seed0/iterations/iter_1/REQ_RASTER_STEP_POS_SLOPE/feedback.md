### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:81: error: Cannot "return" from tasks.
1 error(s) during elaboration.
