`timescale 1ns/1ps

// ===== Requirement Group: REQ_PREDICTOR_INVALID =====
module tb_REQ_PREDICTOR_INVALID;
    reg __req_done = 1'b0;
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
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid not low during idle, cycle %0d", k); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid never asserted for valid input"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_INPUT_READY =====
module tb_REQ_INPUT_READY;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] X on inReady/predValid"); end
      if (inReady !== !dut.predValid)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not complement of predValid"); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] not ready while idle"); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] ready while predictor valid"); end
      if (!dut.predValid && !inReady)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] not ready while no predictor"); end
    end
    inValid = 0;
    for (i = 0; i < 6; i = i + 1) cyc;
    // reset returns to ready
    reset = 1;
    cyc; cyc;
    reset = 0;
    cyc;
    if (inReady !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after reset"); end
    if (seen_ready == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] never ready"); end
    if (seen_pv == 0 || seen_busy == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] never observed not-ready with predictor valid"); end
    $display("PASS: [REQ_INPUT_READY]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_INVALID =====
module tb_REQ_OUTPUT_INVALID;
    reg __req_done = 1'b0;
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
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 while idle (cycle %0d)", k); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid high after reset with no input"); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid stayed high without new input"); end
      idle_check(10);
    end
    // reset asserted: outValid low
    send(4'h7);
    @(negedge clock);
    reset = 1;
    repeat (2) @(negedge clock);
    if (outValid !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid high during reset"); end
    reset = 0;
    idle_check(10);
    $display("PASS: [REQ_OUTPUT_INVALID]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_INPUT_READY u_REQ_INPUT_READY();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();

    initial begin
        wait (u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_INPUT_READY.__req_done && u_REQ_OUTPUT_INVALID.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
