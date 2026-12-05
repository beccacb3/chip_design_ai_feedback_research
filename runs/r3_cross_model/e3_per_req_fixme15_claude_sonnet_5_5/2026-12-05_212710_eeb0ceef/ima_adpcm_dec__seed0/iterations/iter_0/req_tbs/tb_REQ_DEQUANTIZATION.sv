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

  function integer stepof(input integer idx);
    case (idx)
      0: stepof = 7;
      20: stepof = 50;
      40: stepof = 209;
      default: stepof = 7;
    endcase
  endfunction

  task run(input integer idx, input integer pred, input [3:0] code);
    integer step, diff, exp, k;
    reg got;
    reg signed [15:0] s;
    begin
      step = stepof(idx);
      diff = step >>> 3;
      if (code[0]) diff = diff + (step >>> 2);
      if (code[1]) diff = diff + (step >>> 1);
      if (code[2]) diff = diff + step;
      exp = code[3] ? pred - diff : pred + diff;
      @(negedge clock);
      reset = 1; inValid = 0; inStateLoad = 0;
      @(negedge clock);
      @(negedge clock);
      reset = 0;
      inPredictSamp = pred[15:0];
      inStepIndex = idx[6:0];
      inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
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
        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] idx=%0d code=%0d exp=%0d got=%0d",
               idx, code, exp, $signed(s));
      inValid = 0;
    end
  endtask

  integer c, i;
  integer idxs [0:2];
  initial begin
    idxs[0] = 0; idxs[1] = 20; idxs[2] = 40;
    for (i = 0; i < 3; i = i + 1)
      for (c = 0; c < 16; c = c + 1)
        run(idxs[i], 1000, c[3:0]);
    $display("PASS: [REQ_DEQUANTIZATION]");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] timeout");
  end
endmodule
