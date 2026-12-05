### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: A write command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address. When the write command reaches the head of
the pipeline, data from the DQ bus is written to the addressed memory location. Data
masking via DQM prevents individual byte lanes from being written. This requirement
verifies that write commands are correctly pipelined and that data is written to the
correct bank and column with proper masking.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:167: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:168: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:169: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:179: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:180: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:181: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:198: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:199: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:200: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:210: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:211: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:212: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:222: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:223: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:224: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:234: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:235: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:236: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:246: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:247: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:248: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:249: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:250: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:263: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:264: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:265: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:266: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:267: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:280: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:281: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:282: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:283: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:284: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:297: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:298: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:299: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:300: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:301: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:314: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:315: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:316: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:331: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:332: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:333: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:343: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:344: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:345: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:346: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:360: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:361: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:362: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:363: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:377: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:378: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:379: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:380: sorry: overriding the default variable lifetime is not yet supported.
