module tb_REQ_DEQUANTIZATION;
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

  // Real IMA step values, only indices whose step is a multiple of 8
  // (the DUT keeps 3 fractional bits, so the result is then exact).
  function integer stepof(input integer idx);
    case (idx)
      1:  stepof = 8;
      8:  stepof = 16;
      26: stepof = 88;
      42: stepof = 408;
      45: stepof = 544;
      56: stepof = 1552;
      60: stepof = 2272;
      default: stepof = 8;
    endcase
  endfunction

  task run(input integer idx, input integer pred, input [3:0] code);
    integer step, diff, exp, k, mag;
    reg got;
    reg signed [15:0] s;
    reg [15:0] predv;
    reg [6:0] idxv;
    begin
      step = stepof(idx);
      mag = code[2:0];
      // diff = step/8 * (2*mag+1) = step>>3 + weighted step terms
      diff = (step >>> 3) + ((mag & 1) ? (step >>> 2) : 0)
           + ((mag & 2) ? (step >>> 1) : 0) + ((mag & 4) ? step : 0);
      exp = code[3] ? pred - diff : pred + diff;
      predv = pred;
      idxv = idx;
      @(negedge clock);
      reset = 1; inValid = 0; inStateLoad = 0;
      @(negedge clock);
      @(negedge clock);
      reset = 0;
      inPredictSamp = predv;
      inStepIndex = idxv;
      inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      @(negedge clock);
      @(negedge clock);
      @(negedge clock);
      inPCM = code;
      inValid = 1;
      got = 0;
      for (k = 0; k < 12 && !got; k = k + 1) begin
        @(posedge clock);
        #1;
        if (outValid) got = 1;
        @(negedge clock);
        inValid = 0;
      end
      if (!got)
        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] outValid never asserted code=%0d", code);
      s = outSamp;
      if ($signed(s) !== exp)
        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] idx=%0d step=%0d code=%0d exp=%0d got=%0d",
               idx, step, code, exp, $signed(s));
      inValid = 0;
    end
  endtask

  integer c, i;
  integer idxs [0:6];
  initial begin
    idxs[0] = 1;  idxs[1] = 8;  idxs[2] = 26; idxs[3] = 42;
    idxs[4] = 45; idxs[5] = 56; idxs[6] = 60;
    for (i = 0; i < 7; i = i + 1)
      for (c = 0; c < 16; c = c + 1)
        run(idxs[i], 10000, c[3:0]);
    $display("PASS: [REQ_DEQUANTIZATION]");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] timeout");
  end
endmodule
