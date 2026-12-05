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

  integer i, k;
  reg sawLow;

  task tick; begin @(posedge clock); #1; end endtask

  task chk_known; begin
    if (inReady !== 1'b0 && inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady unknown");
  end endtask

  task send(input [3:0] c); begin
    inPCM = c; inValid = 1;
    sawLow = 0;
    for (k = 0; k < 5; k = k + 1) begin
      tick;
      chk_known;
      if (inReady === 1'b0) sawLow = 1;
      if (k == 0) inValid = 0;
    end
    if (!sawLow)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never deasserted after input");
    inValid = 0;
    for (k = 0; k < 3; k = k + 1) tick;
    if (inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 after idle following input");
  end endtask

  initial begin
    tick; tick; tick;
    reset = 0;
    tick; tick;
    chk_known;
    if (inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after reset with no predictor");
    // state load
    inPredictSamp = 16'h0100; inStepIndex = 7'd10; inStateLoad = 1;
    tick;
    inStateLoad = 0;
    tick; tick;
    if (inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after state load idle");
    // idle stability
    for (i = 0; i < 6; i = i + 1) begin
      tick;
      if (inReady !== 1'b1)
        $fatal(1, "FAIL: [REQ_INPUT_READY] ready dropped while idle");
    end
    // several inputs
    for (i = 0; i < 16; i = i + 1) send(i[3:0]);
    // reset returns ready
    reset = 1; tick; tick; reset = 0; tick; tick;
    if (inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after second reset");
    $display("PASS: [REQ_INPUT_READY]");
    $finish;
  end
endmodule
