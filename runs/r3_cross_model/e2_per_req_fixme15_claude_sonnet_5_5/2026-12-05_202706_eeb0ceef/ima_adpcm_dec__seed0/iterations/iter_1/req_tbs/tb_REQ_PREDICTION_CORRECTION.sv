module tb_REQ_PREDICTION_CORRECTION;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock=~clock;

  integer deqv [0:15];
  integer outv [0:15];
  integer nonzero_seen;

  task load(input [15:0] p, input [6:0] s);
    begin
      @(negedge clock);
      inPredictSamp=p; inStepIndex=s; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(6) @(negedge clock); // let stepSize/predictor settle
    end
  endtask

  // apply one code; check prePredSamp = predictor +/- dequantSamp
  task apply(input [3:0] c, output integer deq, output integer o);
    reg [19:0] pre_exp, p20, d20;
    integer k;
    reg got;
    begin
      @(negedge clock);
      inPCM=c; inValid=1;
      #2;
      p20 = {dut.predictorSamp[18], dut.predictorSamp};
      d20 = {1'b0, dut.dequantSamp};
      if (c[3]) pre_exp = p20 - d20; else pre_exp = p20 + d20;
      if (dut.prePredSamp !== pre_exp)
        $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] code %h prePredSamp %h exp %h (pred %h deq %h)",
               c, dut.prePredSamp, pre_exp, p20, d20);
      deq = dut.dequantSamp;
      @(negedge clock);
      inValid=0;
      got=0; k=0;
      while(!got && k<8) begin
        if(outValid) got=1; else begin @(negedge clock); k=k+1; end
      end
      if(!got) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] no outValid for code %h", c);
      o = $signed(outSamp);
      repeat(2) @(negedge clock);
    end
  endtask

  // For each magnitude, add and subtract from same loaded state
  task run_state(input [15:0] p, input [6:0] s, input integer check_sym);
    integer m, da, ds, oa, os, pv, diff;
    begin
      pv = $signed(p);
      for (m=0; m<8; m=m+1) begin
        load(p, s);
        apply(m[3:0], da, oa);
        load(p, s);
        apply({1'b1, m[2:0]}, ds, os);
        if (da !== ds)
          $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] dequant differs for sign, mag %0d: %0d vs %0d", m, da, ds);
        if (da != 0) nonzero_seen = nonzero_seen + 1;
        if (check_sym) begin
          // add result above predictor, subtract result below (not saturated)
          diff = (oa - pv) - (pv - os);
          if (diff < -1 || diff > 1)
            $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] asymmetric outputs mag %0d add %0d sub %0d pred %0d", m, oa, os, pv);
          if (oa < pv || os > pv)
            $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] wrong direction mag %0d add %0d sub %0d pred %0d", m, oa, os, pv);
          if (m >= 4 && !(oa > pv && os < pv))
            $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] no movement mag %0d add %0d sub %0d", m, oa, os);
        end
      end
    end
  endtask

  integer i, d, o;
  initial begin
    nonzero_seen = 0;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);

    run_state(16'sd1000, 7'd20, 1);
    run_state(16'sd0,    7'd40, 1);
    run_state(16'hF000,  7'd30, 1);   // negative predictor
    run_state(16'sd5000, 7'd10, 1);
    run_state(16'hE000,  7'd50, 1);
    // extreme predictors (saturation region): check internal sum only
    run_state(16'h7F00,  7'd60, 0);
    run_state(16'h8100,  7'd60, 0);

    // continuous sequence: prediction correction on running state
    load(16'sd0, 7'd10);
    for (i=0;i<40;i=i+1) apply(((i*5)+3)&15, d, o);

    if (nonzero_seen == 0)
      $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] dequantized difference always zero");
    $display("PASS: [REQ_PREDICTION_CORRECTION]");
    $finish;
  end
endmodule
