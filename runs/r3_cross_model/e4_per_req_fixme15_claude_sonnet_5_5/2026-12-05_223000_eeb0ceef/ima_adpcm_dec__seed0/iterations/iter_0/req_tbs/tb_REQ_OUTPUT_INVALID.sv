module tb_REQ_OUTPUT_INVALID;
  reg clock = 0;
  reg reset = 1;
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

  task idle_check(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clock);
        inValid = 0;
        inStateLoad = 0;
        inPCM = $random;
        inPredictSamp = $random;
        inStepIndex = $random;
        @(posedge clock);
        #1;
        if (outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 while idle (no predictor valid)");
      end
    end
  endtask

  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    // settle after reset
    @(negedge clock);
    inValid = 0; inStateLoad = 0;
    @(posedge clock); #1;
    if (outValid !== 1'b0)
      $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 after reset");
    idle_check(20);

    // load state, let it settle
    @(negedge clock);
    inPredictSamp = 16'h1234; inStepIndex = 7'd20; inStateLoad = 1;
    @(negedge clock);
    inStateLoad = 0;
    repeat (4) @(negedge clock);
    idle_check(20);

    // one decode, then idle
    @(negedge clock);
    inPCM = 4'h5; inValid = 1;
    @(negedge clock);
    inValid = 0;
    repeat (4) @(negedge clock);
    idle_check(30);

    // reset during operation
    @(negedge clock);
    inPCM = 4'h3; inValid = 1;
    @(negedge clock);
    inValid = 0; reset = 1;
    @(posedge clock); #1;
    @(negedge clock);
    reset = 0;
    @(posedge clock); #1;
    if (outValid !== 1'b0)
      $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 after mid-operation reset");
    repeat (3) @(negedge clock);
    idle_check(20);

    $display("PASS: [REQ_OUTPUT_INVALID]");
    $finish;
  end
endmodule
