`timescale 1ns/1ps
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
  integer i;
  reg seen;

  ima_adpcm_dec dut(.clock(clock), .reset(reset), .inPCM(inPCM), .inValid(inValid),
    .inReady(inReady), .inPredictSamp(inPredictSamp), .inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad), .outSamp(outSamp), .outValid(outValid));

  always #5 clock = ~clock;

  task idle_check(input integer n);
    integer k;
    begin
      inValid = 0; reset = 0; inStateLoad = 0;
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clock);
        inPCM = k[3:0];
        if (k >= 3 && outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid not low during idle, cycle %0d", k);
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
    @(negedge clock);
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    reset = 0;
    inPredictSamp = 16'h0100; inStepIndex = 7'd10; inStateLoad = 1;
    @(negedge clock);
    inStateLoad = 0;

    // idle after load
    idle_check(10);

    // valid sample must produce outValid, then idle clears it
    for (i = 0; i < 4; i = i + 1) begin
      seen = 0;
      @(negedge clock);
      inPCM = 4'h3 + i[3:0]; inValid = 1;
      @(negedge clock);
      inValid = 0;
      if (outValid === 1'b1) seen = 1;
      @(negedge clock);
      if (outValid === 1'b1) seen = 1;
      @(negedge clock);
      if (outValid === 1'b1) seen = 1;
      if (!seen)
        $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid never asserted for valid input");
      idle_check(12);
    end

    // idle after state load following activity
    send(4'h7);
    @(negedge clock);
    inPredictSamp = 16'h1234; inStepIndex = 7'd20; inStateLoad = 1;
    @(negedge clock);
    inStateLoad = 0;
    idle_check(10);

    // idle after reset following activity
    send(4'h9);
    @(negedge clock);
    reset = 1;
    @(negedge clock);
    reset = 0;
    idle_check(10);

    $display("PASS: [REQ_PREDICTOR_INVALID]");
    $finish;
  end
endmodule
