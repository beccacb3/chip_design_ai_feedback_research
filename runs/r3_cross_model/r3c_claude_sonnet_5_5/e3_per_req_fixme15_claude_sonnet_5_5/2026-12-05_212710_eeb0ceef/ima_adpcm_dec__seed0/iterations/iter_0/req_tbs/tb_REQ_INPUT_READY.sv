module tb_REQ_INPUT_READY;
  reg clock = 0;
  reg reset = 1;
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

  integer i;
  integer seen_notready;

  task tick;
    begin
      @(negedge clock);
    end
  endtask

  initial begin
    seen_notready = 0;
    tick; tick;
    reset = 0;
    tick;
    // ready when no predictor
    for (i = 0; i < 5; i = i + 1) begin
      if (inReady !== 1'b1)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 when idle after reset");
      tick;
    end
    // load state and send inputs
    inPredictSamp = 16'h0100; inStepIndex = 7'd10; inStateLoad = 1;
    tick;
    inStateLoad = 0;
    for (i = 0; i < 6; i = i + 1) begin
      if (inReady === 1'b0) seen_notready = 1;
      if (outValid === 1'b1 && inReady !== 1'b0)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady high while outValid/predictor valid");
      tick;
    end
    for (i = 0; i < 8; i = i + 1) begin
      inPCM = i[3:0] + 4'd1;
      inValid = 1;
      tick;
      if (inReady === 1'b0) seen_notready = 1;
      if (outValid === 1'b1 && inReady !== 1'b0)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady high while predictor valid");
      inValid = 0;
      tick;
      if (inReady === 1'b0) seen_notready = 1;
      if (outValid === 1'b1 && inReady !== 1'b0)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady high while predictor valid (idle)");
    end
    // X check
    if (^inReady === 1'bx)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady is X/Z");
    // reset returns to ready
    reset = 1; tick; tick; reset = 0; tick;
    if (inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 after reset");
    $display("PASS: [REQ_INPUT_READY]");
    $finish;
  end
endmodule
