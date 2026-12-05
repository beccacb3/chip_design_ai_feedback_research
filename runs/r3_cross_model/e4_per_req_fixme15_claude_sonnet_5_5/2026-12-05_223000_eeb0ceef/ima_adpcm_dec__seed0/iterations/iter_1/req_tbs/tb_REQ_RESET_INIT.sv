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

  reg [15:0] s;
  reg [15:0] ref0, ref1, ref2, ref3;
  reg [15:0] d0, d1, d2, d3;
  integer k;

  task do_reset(input busy);
    begin
      @(negedge clock);
      reset = 1;
      inValid = busy;
      inPCM = 4'h7;
      @(negedge clock);
      @(negedge clock);
      #1;
      if (outValid !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not 0 in reset");
      if (outSamp !== 16'd0) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not 0 in reset");
      @(negedge clock);
      reset = 0;
      inValid = 0;
      inPCM = 0;
      @(negedge clock);
    end
  endtask

  task load_state(input [15:0] p, input [6:0] st);
    begin
      @(negedge clock);
      inPredictSamp = p; inStepIndex = st; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      repeat (4) @(negedge clock);
    end
  endtask

  // Decode one code; capture first outValid
  task decode(input [3:0] c, output [15:0] o);
    integer i, w;
    reg got;
    begin
      got = 0; o = 0;
      @(negedge clock);
      w = 0;
      while (inReady !== 1'b1 && w < 20) begin
        @(negedge clock); w = w + 1;
      end
      inPCM = c; inValid = 1;
      for (i = 0; i < 12 && !got; i = i + 1) begin
        @(posedge clock); #1;
        if (outValid === 1'b1) begin got = 1; o = outSamp; end
        if (i == 0 && !got) begin @(negedge clock); inValid = 0; end
      end
      @(negedge clock);
      inValid = 0;
      if (!got) $fatal(1, "FAIL: [REQ_RESET_INIT] no outValid after decode");
      repeat (4) @(negedge clock);
    end
  endtask

  // Sequence of 4 decodes showing predictor and step index effects
  task seq4(output [15:0] a, output [15:0] b, output [15:0] c, output [15:0] d);
    begin
      decode(4'h7, a);
      decode(4'h7, b);
      decode(4'h3, c);
      decode(4'h5, d);
    end
  endtask

  task check_fresh(input [255:0] tag);
    begin
      seq4(d0, d1, d2, d3);
      if (d0 !== ref0 || d1 !== ref1 || d2 !== ref2 || d3 !== ref3)
        $fatal(1, "FAIL: [REQ_RESET_INIT] decode sequence after reset differs from zero-state reference");
    end
  endtask

  task idle_check;
    begin
      repeat (3) begin
        @(negedge clock); #1;
        if (outValid !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted idle after reset");
        if (outSamp !== 16'd0) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp nonzero after reset");
      end
    end
  endtask

  initial begin
    do_reset(0);
    idle_check();

    // Reference from explicit zero state load
    load_state(16'd0, 7'd0);
    seq4(ref0, ref1, ref2, ref3);

    // Reset again; sequence must match reference
    do_reset(0);
    idle_check();
    check_fresh("r1");

    // Dirty state, confirm it changes behavior, then reset with busy input
    load_state(16'h1234, 7'd40);
    seq4(d0, d1, d2, d3);
    if (d0 === ref0 && d1 === ref1 && d2 === ref2 && d3 === ref3)
      $fatal(1, "FAIL: [REQ_RESET_INIT] dirty state indistinguishable from reset state");
    decode(4'h6, s);
    do_reset(1);
    idle_check();
    check_fresh("r2");

    // Reset asserted together with state load: reset wins
    for (k = 0; k < 2; k = k + 1) begin
      load_state(16'h4000, 7'd60);
      decode(4'h7, s);
      @(negedge clock);
      reset = 1; inStateLoad = 1; inPredictSamp = 16'h7000; inStepIndex = 7'd50;
      @(negedge clock); @(negedge clock); #1;
      if (outValid !== 1'b0 || outSamp !== 16'd0)
        $fatal(1, "FAIL: [REQ_RESET_INIT] outputs not cleared with reset+load");
      @(negedge clock);
      reset = 0; inStateLoad = 0;
      inPredictSamp = 0; inStepIndex = 0;
      @(negedge clock);
      idle_check();
      check_fresh("r3");
    end

    $display("PASS: [REQ_RESET_INIT]");
    $finish;
  end
endmodule
