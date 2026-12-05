### Requirement Group `[REQ_READ_OPERATION]`
Requirement: A read command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address, and the CAS latency determines the pipeline
stage. When the read command reaches the head of the pipeline, the data from the
addressed memory location is read and driven onto the DQ bus after the access time.
Data masking via DQM can inhibit output on individual byte lanes. This requirement
verifies that read commands are correctly pipelined and that data is read from the
correct bank and column.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:75: warning: task definition for "read_command_cas_latency_3" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:85: warning: task definition for "read_command_cas_latency_2" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:95: warning: task definition for "read_with_auto_precharge" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:105: warning: task definition for "read_bank0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:115: warning: task definition for "read_bank1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:125: warning: task definition for "read_bank2" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:135: warning: task definition for "read_bank3" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:145: warning: task definition for "read_transfer_bank0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:155: warning: task definition for "read_transfer_bank1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:165: warning: task definition for "read_transfer_bank2" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:175: warning: task definition for "read_transfer_bank3" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:185: warning: task definition for "read_without_auto_precharge" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:51: error: Dq Unable to assign to unresolved wires.
1 error(s) during elaboration.
