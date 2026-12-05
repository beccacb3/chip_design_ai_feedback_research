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

  // Load state, idle, send one code, capture first valid output.
  task run(input integer p, input integer s, input [3:0] c, output integer o);
    integer n, w;
    reg got;
    reg [15:0] p16;
    reg [6:0] s7;
    begin
      p16 = p; s7 = s;
      @(negedge clock);
      inPredictSamp = p16; inStepIndex = s7; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      repeat (4) @(negedge clock);
      w = 0;
      while (!inReady && w < 20) begin @(negedge clock); w = w + 1; end
      if (!inReady) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] inReady never asserted");
      inPCM = c; inValid = 1;
      got = 0; o = 0;
      for (n = 0; n < 10 && !got; n = n + 1) begin
        @(posedge clock);
        #1;
        if (outValid) begin
          got = 1;
          o = $signed(outSamp);
        end
        if (n == 0) begin
          @(negedge clock);
          inValid = 0;
        end
      end
      inValid = 0;
      if (!got) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] no outValid for code %h", c);
      repeat (3) @(negedge clock);
    end
  endtask

  integer ps [0:2];
  integer ss [0:4];
  integer k, i, m;
  integer oa, os, diff, diffsub, prev, prevs, dd;

  initial begin
    ps[0]=0; ps[1]=10000; ps[2]=-10000;
    ss[0]=0; ss[1]=10; ss[2]=30; ss[3]=50; ss[4]=70;
    repeat (3) @(negedge clock);
    reset = 0;
    @(negedge clock);

    for (k = 0; k < 3; k = k + 1)
      for (i = 0; i < 5; i = i + 1) begin
        prev = 0; prevs = 0;
        for (m = 0; m < 8; m = m + 1) begin
          // sign=0: add difference
          run(ps[k], ss[i], m[3:0], oa);
          diff = oa - ps[k];
          if (diff < 0)
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add decreased predictor p=%0d s=%0d c=%0d out=%0d", ps[k], ss[i], m, oa);
          if (diff < prev)
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add diff not monotonic p=%0d s=%0d c=%0d", ps[k], ss[i], m);
          prev = diff;
          // sign=1: subtract difference
          run(ps[k], ss[i], {1'b1, m[2:0]}, os);
          diffsub = ps[k] - os;
          if (diffsub < 0)
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] subtract increased predictor p=%0d s=%0d c=%0d out=%0d", ps[k], ss[i], m, os);
          if (diffsub < prevs)
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] sub diff not monotonic p=%0d s=%0d c=%0d", ps[k], ss[i], m);
          prevs = diffsub;
          // magnitudes must match within rounding of 1 LSB
          dd = diff - diffsub;
          if (dd < 0) dd = -dd;
          if (dd > 1)
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add/sub magnitude mismatch p=%0d s=%0d c=%0d add_diff=%0d sub_diff=%0d", ps[k], ss[i], m, diff, diffsub);
          if (ss[i] >= 30 && m == 7 && (diff == 0 || diffsub == 0))
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] zero difference for large step p=%0d s=%0d", ps[k], ss[i]);
        end
      end

    // Saturation (output fits 16 bits)
    run(32000, 80, 4'h7, oa);
    if (oa !== 32767)
      $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] positive overflow not clamped got %0d", oa);
    run(-32000, 80, 4'hF, os);
    if (os !== -32768)
      $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] negative overflow not clamped got %0d", os);

    $display("PASS: [REQ_PREDICTION_CORRECTION]");
    $finish;
  end
endmodule
