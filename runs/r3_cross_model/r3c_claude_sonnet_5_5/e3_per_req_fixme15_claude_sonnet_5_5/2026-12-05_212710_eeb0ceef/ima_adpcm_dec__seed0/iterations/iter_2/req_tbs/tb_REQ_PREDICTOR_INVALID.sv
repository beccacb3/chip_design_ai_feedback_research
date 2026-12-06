module tb_REQ_PREDICTOR_INVALID;
  reg clock = 0;
  reg reset = 0;
  reg [3:0] inPCM = 0;
  reg inValid = 0;
  reg [15:0] inPredictSamp = 0;
  reg [6:0] inStepIndex = 0;
  reg inStateLoad = 0;
  wire inReady;
  wire [15:0] outSamp;
  wire outValid;

  ima_adpcm_dec dut(.clock(clock), .reset(reset), .inPCM(inPCM), .inValid(inValid),
    .inReady(inReady), .inPredictSamp(inPredictSamp), .inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad), .outSamp(outSamp), .outValid(outValid));

  always #5 clock = ~clock;

  integer i, k;
  reg seen;

  task idle_check(input integer n);
    integer j;
    begin
      // allow pipeline to settle
      for (j = 0; j < 3; j = j + 1) @(negedge clock);
      for (j = 0; j < n; j = j + 1) begin
        inPCM = $random;
        if (outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid not low during idle (no valid input)");
        @(negedge clock);
      end
    end
  endtask

  initial begin
    @(negedge clock);
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    reset = 0;
    inStateLoad = 1;
    inPredictSamp = 16'h0100;
    inStepIndex = 7'd10;
    @(negedge clock);
    inStateLoad = 0;
    @(negedge clock);
    idle_check(8);

    for (k = 0; k < 3; k = k + 1) begin
      seen = 0;
      for (i = 0; i < 6; i = i + 1) begin
        inValid = 1;
        inPCM = i + k;
        @(negedge clock);
        if (outValid === 1'b1) seen = 1;
      end
      inValid = 0;
      for (i = 0; i < 3; i = i + 1) begin
        @(negedge clock);
        if (outValid === 1'b1) seen = 1;
      end
      if (!seen)
        $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid never asserted for valid inputs");
      idle_check(10);
    end

    // single valid sample then idle
    inValid = 1; inPCM = 4'h9;
    @(negedge clock);
    inValid = 0;
    idle_check(10);

    $display("PASS: [REQ_PREDICTOR_INVALID]");
    $finish;
  end
endmodule
