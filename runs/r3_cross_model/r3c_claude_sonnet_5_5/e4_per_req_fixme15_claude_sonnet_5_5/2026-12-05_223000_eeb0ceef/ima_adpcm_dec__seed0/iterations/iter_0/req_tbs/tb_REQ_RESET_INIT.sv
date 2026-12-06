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

  task do_reset(input integer busy);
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
    end
  endtask

  task load_state(input [15:0] p, input [6:0] s);
    begin
      @(negedge clock);
      inPredictSamp = p; inStepIndex = s; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      repeat (3) @(negedge clock);
    end
  endtask

  task decode(input [3:0] c, output [15:0] s);
    integer i;
    reg got;
    begin
      got = 0; s = 0;
      @(negedge clock);
      inPCM = c; inValid = 1;
      for (i = 0; i < 8 && !got; i = i + 1) begin
        @(posedge clock); #1;
        if (outValid === 1'b1) begin got = 1; s = outSamp; end
        if (i == 0) begin @(negedge clock); inValid = 0; end
      end
      inValid = 0;
      if (!got) $fatal(1, "FAIL: [REQ_RESET_INIT] no outValid after decode");
      repeat (3) @(negedge clock);
    end
  endtask

  reg [15:0] s;
  integer k;

  initial begin
    // initial reset
    do_reset(0);
    // outputs deasserted after reset while idle
    repeat (3) begin
      @(negedge clock); #1;
      if (outValid !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted idle after reset");
      if (outSamp !== 16'd0) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp nonzero after reset");
    end
    // decode with reset state: predictor 0, step index 0
    decode(4'h4, s);
    if (s !== 16'd7) $fatal(1, "FAIL: [REQ_RESET_INIT] first decode after reset wrong (pred/step index not cleared)");

    // dirty the state, then reset again
    load_state(16'h1234, 7'd40);
    decode(4'h6, s);
    decode(4'h7, s);
    do_reset(1);
    decode(4'h4, s);
    if (s !== 16'd7) $fatal(1, "FAIL: [REQ_RESET_INIT] state not cleared by second reset");

    // reset while state load asserted
    for (k = 0; k < 2; k = k + 1) begin
      load_state(16'h4000, 7'd60);
      @(negedge clock);
      reset = 1; inStateLoad = 1; inPredictSamp = 16'h7000; inStepIndex = 7'd50;
      @(negedge clock); @(negedge clock); #1;
      if (outValid !== 1'b0 || outSamp !== 16'd0)
        $fatal(1, "FAIL: [REQ_RESET_INIT] outputs not cleared with reset+load");
      reset = 0; inStateLoad = 0;
      @(negedge clock);
    end

    $display("PASS: [REQ_RESET_INIT]");
    $finish;
  end
endmodule
