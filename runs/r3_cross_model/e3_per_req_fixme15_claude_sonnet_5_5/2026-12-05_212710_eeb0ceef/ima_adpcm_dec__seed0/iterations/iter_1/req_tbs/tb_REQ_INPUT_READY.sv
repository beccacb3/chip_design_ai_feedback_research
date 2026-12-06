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
  integer seen_ready_after;

  task tick;
    begin
      @(negedge clock);
    end
  endtask

  // Check inReady is consistent with the internal predictor-valid flag
  task chk;
    begin
      if (^inReady === 1'bx)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady is X/Z");
      if (inReady !== !dut.predValid)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady does not match !predValid");
      if (inReady === 1'b0) seen_notready = seen_notready + 1;
      else if (seen_notready > 0) seen_ready_after = seen_ready_after + 1;
    end
  endtask

  initial begin
    seen_notready = 0;
    seen_ready_after = 0;
    tick; tick;
    reset = 0;
    tick;
    // ready_when_no_predictor: after reset, nothing loaded
    for (i = 0; i < 4; i = i + 1) begin
      if (inReady !== 1'b1)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 when no predictor after reset");
      chk;
      tick;
    end
    // load state, then observe
    inPredictSamp = 16'h0100; inStepIndex = 7'd10; inStateLoad = 1;
    tick;
    inStateLoad = 0;
    for (i = 0; i < 6; i = i + 1) begin
      chk;
      tick;
    end
    // gapped inputs
    for (i = 0; i < 8; i = i + 1) begin
      inPCM = i[3:0] + 4'd1;
      inValid = 1;
      tick;
      chk;
      inValid = 0;
      tick;
      chk;
    end
    // consecutive inputs
    inValid = 1;
    for (i = 0; i < 16; i = i + 1) begin
      inPCM = i[3:0];
      tick;
      chk;
    end
    inValid = 0;
    for (i = 0; i < 4; i = i + 1) begin
      tick;
      chk;
    end
    // state load while running
    inPredictSamp = 16'h7000; inStepIndex = 7'd40; inStateLoad = 1;
    tick;
    inStateLoad = 0;
    for (i = 0; i < 4; i = i + 1) begin
      chk;
      tick;
    end
    // reset mid-stream returns to ready
    inValid = 1; inPCM = 4'h5;
    tick;
    reset = 1; inValid = 0;
    tick; tick;
    reset = 0;
    tick;
    if (inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 after reset (no predictor)");
    chk;
    if (seen_notready == 0)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never deasserted while predictor valid");
    if (seen_ready_after == 0)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never returned high after predictor consumed");
    $display("PASS: [REQ_INPUT_READY]");
    $finish;
  end
endmodule
