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

  integer i;
  reg got;

  task do_reset;
    begin
      @(negedge clock);
      reset = 1; inValid = 0; inStateLoad = 0;
      @(negedge clock);
      if (outValid !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not cleared");
      if (outSamp !== 16'd0) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared");
      @(negedge clock);
      if (outValid !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not cleared (2)");
      if (outSamp !== 16'd0) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared (2)");
      reset = 0;
    end
  endtask

  task send(input [3:0] c);
    begin
      @(negedge clock);
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
    end
  endtask

  initial begin
    // initial reset, then dirty state
    do_reset;
    @(negedge clock);
    inPredictSamp = 16'd1000; inStepIndex = 7'd20; inStateLoad = 1;
    @(negedge clock);
    inStateLoad = 0;
    send(4'h7);
    send(4'h3);
    repeat (3) @(negedge clock);

    // reset again with dirty state
    do_reset;

    // decode after reset: expect predictor 0, stepIndex 0
    @(negedge clock);
    inPCM = 4'h4; inValid = 1;
    got = 0;
    for (i = 0; i < 8; i = i + 1) begin
      @(negedge clock);
      inValid = 0;
      if (!got && outValid === 1'b1) begin
        got = 1;
        if (outSamp !== 16'd7)
          $fatal(1, "FAIL: [REQ_RESET_INIT] predictor/stepIndex not cleared, outSamp=%0d", outSamp);
      end
    end
    if (!got) $fatal(1, "FAIL: [REQ_RESET_INIT] no output after reset decode");

    $display("PASS: [REQ_RESET_INIT]");
    $finish;
  end
endmodule
