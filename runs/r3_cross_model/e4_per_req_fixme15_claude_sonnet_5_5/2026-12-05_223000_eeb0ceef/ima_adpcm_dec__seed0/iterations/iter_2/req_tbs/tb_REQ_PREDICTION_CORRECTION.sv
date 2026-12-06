module tb_REQ_PREDICTION_CORRECTION;
  reg clock = 0, reset = 1;
  reg [3:0] inPCM = 0;
  reg inValid = 0;
  reg [15:0] inPredictSamp = 0;
  reg [6:0] inStepIndex = 0;
  reg inStateLoad = 0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock), .reset(reset), .inPCM(inPCM), .inValid(inValid),
    .inReady(inReady), .inPredictSamp(inPredictSamp), .inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad), .outSamp(outSamp), .outValid(outValid));

  always #5 clock = ~clock;

  // Step-table independent: from an identical loaded state, code c (sign=0)
  // must add D and code c|8 (sign=1) must subtract the same D.

  task idle(input integer n);
    integer q;
    begin
      for (q = 0; q < n; q = q + 1) @(negedge clock);
    end
  endtask

  task load(input [15:0] p, input [6:0] ix);
    begin
      @(negedge clock);
      inValid = 0;
      inPredictSamp = p; inStepIndex = ix; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      inPredictSamp = 16'h0; inStepIndex = 7'h0;
      idle(8);
    end
  endtask

  // Decode one code from freshly loaded state, return output sample
  task run_code(input [15:0] p, input [6:0] ix, input [3:0] c, output integer res);
    integer k, w;
    reg got;
    begin
      load(p, ix);
      w = 0;
      while (inReady !== 1'b1 && w < 30) begin @(negedge clock); w = w + 1; end
      if (inReady !== 1'b1)
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] inReady never asserted");
      // let stale outValid drop (best effort)
      w = 0;
      while (outValid === 1'b1 && w < 10) begin @(negedge clock); w = w + 1; end
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      inPCM = 4'h0;
      got = 0;
      for (k = 0; k < 12 && !got; k = k + 1) begin
        if (outValid === 1'b1) got = 1; else @(negedge clock);
      end
      if (!got)
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outValid not seen for code %0d", c);
      if (^outSamp === 1'bx)
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outSamp is X for code %0d", c);
      res = $signed(outSamp);
      idle(3);
    end
  endtask

  task check_state(input [15:0] p, input [6:0] ix);
    integer c, p0, a, b, da, db, prevd;
    begin
      p0 = $signed(p);
      prevd = -1;
      for (c = 0; c < 8; c = c + 1) begin
        run_code(p, ix, c[3:0], a);
        run_code(p, ix, c[3:0] | 4'h8, b);
        da = a - p0;
        db = p0 - b;
        if (da < 0)
          $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add case code %0d moved predictor down (p=%0d out=%0d)", c, p0, a);
        if (db < 0)
          $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] subtract case code %0d moved predictor up (p=%0d out=%0d)", c|8, p0, b);
        if (da != db)
          $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add/sub magnitude mismatch code %0d: +%0d vs -%0d (p=%0d idx=%0d)", c, da, db, p0, ix);
        if (da < prevd)
          $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] difference not monotonic at code %0d (%0d < %0d)", c, da, prevd);
        prevd = da;
      end
      // largest magnitude must produce a nonzero difference
      if (prevd <= 0)
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] code 7 produced zero difference (p=%0d idx=%0d)", p0, ix);
    end
  endtask

  integer s;
  reg [15:0] ps [0:5];
  reg [6:0]  is_ [0:5];

  initial begin
    ps[0] = 16'd0;     is_[0] = 7'd20;
    ps[1] = 16'd1000;  is_[1] = 7'd40;
    ps[2] = 16'hF000;  is_[2] = 7'd10;
    ps[3] = 16'd0;     is_[3] = 7'd12;
    ps[4] = 16'd500;   is_[4] = 7'd30;
    ps[5] = 16'hFC00;  is_[5] = 7'd50;
    repeat (3) @(negedge clock);
    reset = 0;
    idle(3);
    for (s = 0; s < 6; s = s + 1) check_state(ps[s], is_[s]);
    $display("PASS: [REQ_PREDICTION_CORRECTION]");
    $finish;
  end
endmodule
