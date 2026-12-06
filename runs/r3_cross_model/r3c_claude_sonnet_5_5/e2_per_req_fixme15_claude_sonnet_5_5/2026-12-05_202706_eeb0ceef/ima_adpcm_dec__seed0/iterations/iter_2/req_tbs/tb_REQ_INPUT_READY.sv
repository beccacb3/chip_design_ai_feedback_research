module tb_REQ_INPUT_READY;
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

  integer i;
  integer seen_ready = 0, seen_busy = 0, seen_pv = 0;

  task chk;
    begin
      if (dut.predValid === 1'bx || inReady === 1'bx)
        $fatal(1, "FAIL: [REQ_INPUT_READY] X on inReady/predValid");
      if (inReady !== !dut.predValid)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not complement of predValid");
      if (inReady) seen_ready = seen_ready + 1; else seen_busy = seen_busy + 1;
      if (dut.predValid) seen_pv = seen_pv + 1;
    end
  endtask

  task cyc;
    begin
      @(negedge clock);
      chk;
    end
  endtask

  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    inValid = 0;
    // no predictor: ready
    for (i = 0; i < 5; i = i + 1) begin
      cyc;
      if (inReady !== 1'b1)
        $fatal(1, "FAIL: [REQ_INPUT_READY] not ready while idle");
    end
    // state load
    inPredictSamp = 16'h0100; inStepIndex = 7'd10; inStateLoad = 1;
    cyc;
    inStateLoad = 0;
    cyc; cyc;
    // send valid input and watch
    for (i = 0; i < 60; i = i + 1) begin
      inPCM = $random;
      inValid = (i % 3 != 2);
      cyc;
      if (dut.predValid && inReady)
        $fatal(1, "FAIL: [REQ_INPUT_READY] ready while predictor valid");
      if (!dut.predValid && !inReady)
        $fatal(1, "FAIL: [REQ_INPUT_READY] not ready while no predictor");
    end
    inValid = 0;
    for (i = 0; i < 6; i = i + 1) cyc;
    // reset returns to ready
    reset = 1;
    cyc; cyc;
    reset = 0;
    cyc;
    if (inReady !== 1'b1)
      $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after reset");
    if (seen_ready == 0)
      $fatal(1, "FAIL: [REQ_INPUT_READY] never ready");
    if (seen_pv == 0 || seen_busy == 0)
      $fatal(1, "FAIL: [REQ_INPUT_READY] never observed not-ready with predictor valid");
    $display("PASS: [REQ_INPUT_READY]");
    $finish;
  end
endmodule
