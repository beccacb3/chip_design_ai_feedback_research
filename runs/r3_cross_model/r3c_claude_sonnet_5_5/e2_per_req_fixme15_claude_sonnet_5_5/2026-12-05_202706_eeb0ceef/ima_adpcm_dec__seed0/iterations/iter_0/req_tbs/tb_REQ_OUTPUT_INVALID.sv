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

  integer i, hi;

  task idle_check(input integer n);
    integer k;
    begin
      inValid = 0; inStateLoad = 0;
      // allow pipeline to flush
      repeat (4) @(negedge clock);
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clock);
        if (outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 while idle (cycle %0d)", k);
      end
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
    repeat (3) @(negedge clock);
    reset = 0;
    // right after reset, no input
    for (i = 0; i < 6; i = i + 1) begin
      @(negedge clock);
      if (outValid !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid high after reset with no input");
    end
    // load state, then idle
    @(negedge clock);
    inPredictSamp = 16'h1234; inStepIndex = 7'd20; inStateLoad = 1;
    @(negedge clock);
    inStateLoad = 0;
    idle_check(10);
    // single inputs followed by idle
    for (i = 0; i < 5; i = i + 1) begin
      send(i * 3);
      hi = 0;
      repeat (6) begin
        @(negedge clock);
        if (outValid === 1'b1) hi = hi + 1;
      end
      if (hi > 2)
        $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid stayed high without new input");
      idle_check(10);
    end
    // reset asserted: outValid low
    send(4'h7);
    @(negedge clock);
    reset = 1;
    repeat (2) @(negedge clock);
    if (outValid !== 1'b0)
      $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid high during reset");
    reset = 0;
    idle_check(10);
    $display("PASS: [REQ_OUTPUT_INVALID]");
    $finish;
  end
endmodule
