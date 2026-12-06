### Requirement Group `[REQ_DEC_MIXCOLUMNS]`
Requirement: Computes the AES inverse MixColumns transformation of the supplied input column using mix_out_enc and the intermediate decryption correction values.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mix_columns__seed0/iterations/iter_1/req_tbs/tb_REQ_DEC_MIXCOLUMNS.sv:85: FAIL: [REQ_DEC_MIXCOLUMNS] dec_input_nonzero: mix_out_enc mismatch. Input=01020304 Expected=0f00050e Got=0304090a
       Time: 3000 Scope: tb_REQ_DEC_MIXCOLUMNS.check_enc
