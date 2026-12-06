module tb_REQ_RESET_INIT;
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

  integer k;
  reg got;

  task do_reset;
    begin
      @(negedge clock);
      reset = 1; inValid = 0; inStateLoad = 0;
      @(negedge clock);
      if (outValid !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not cleared");
      if (outSamp !== 16'h0000) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared");
      @(negedge clock);
      if (outValid !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid set during reset");
      if (outSamp !== 16'h0000) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp nonzero during reset");
      reset = 0;
    end
  endtask

  task dirty_state;
    begin
      @(negedge clock);
      inPredictSamp = 16'h1234; inStepIndex = 7'd40; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      for (k = 0; k < 4; k = k + 1) begin
        inPCM = 4'h7; inValid = 1;
        @(negedge clock);
      end
      inValid = 0;
      repeat (3) @(negedge clock);
    end
  endtask

  task check_decode;
    begin
      // after reset: predictor 0, stepIndex 0 (step 7); code 7 -> 11
      @(negedge clock);
      inPCM = 4'h7; inValid = 1;
      got = 0;
      for (k = 0; k < 6; k = k + 1) begin
        @(negedge clock);
        inValid = 0;
        if (!got && outValid === 1'b1) begin
          got = 1;
          if (outSamp !== 16'd11)
            $fatal(1, "FAIL: [REQ_RESET_INIT] post-reset decode wrong, predictor/stepIndex not cleared");
        end
      end
      if (!got) $fatal(1, "FAIL: [REQ_RESET_INIT] no output after reset decode");
    end
  endtask

  initial begin
    do_reset;
    dirty_state;
    do_reset;
    check_decode;
    dirty_state;
    do_reset;
    check_decode;
    $display("PASS: [REQ_RESET_INIT]");
    $finish;
  end
endmodule
