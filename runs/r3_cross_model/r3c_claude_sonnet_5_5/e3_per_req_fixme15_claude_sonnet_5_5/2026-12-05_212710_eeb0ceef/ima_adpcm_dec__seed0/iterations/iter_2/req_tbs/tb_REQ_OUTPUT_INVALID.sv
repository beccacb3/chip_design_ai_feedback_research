module tb_REQ_OUTPUT_INVALID;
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

  integer i;

  task idle_check(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(posedge clock);
        #1;
        inPCM = $random;
        inPredictSamp = $random;
        inStepIndex = $random;
        @(negedge clock);
        if (outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid set while no predictor/input activity");
      end
    end
  endtask

  task drive(input [3:0] p);
    begin
      @(posedge clock); #1;
      inValid = 1; inPCM = p;
      @(posedge clock); #1;
      inValid = 0;
    end
  endtask

  initial begin
    repeat (3) @(posedge clock);
    #1 reset = 0;
    // drain after reset, then check idle
    repeat (4) @(posedge clock);
    idle_check(20);

    // load state, then idle
    @(posedge clock); #1;
    inStateLoad = 1; inPredictSamp = 16'h1234; inStepIndex = 7'd20;
    @(posedge clock); #1;
    inStateLoad = 0;
    repeat (4) @(posedge clock);
    idle_check(20);

    // feed samples, stop, then outValid must drop
    for (i = 0; i < 8; i = i + 1) begin
      drive(i[3:0] + 4'd3);
      repeat (4) @(posedge clock);
      #1;
      idle_check(10);
    end

    // back-to-back burst then idle
    @(posedge clock); #1;
    inValid = 1;
    for (i = 0; i < 6; i = i + 1) begin
      inPCM = i[3:0];
      @(posedge clock); #1;
    end
    inValid = 0;
    repeat (4) @(posedge clock);
    idle_check(30);

    // reset mid-activity then idle
    @(posedge clock); #1;
    reset = 1;
    @(posedge clock); #1;
    @(posedge clock); #1;
    reset = 0;
    repeat (4) @(posedge clock);
    idle_check(20);

    $display("PASS: [REQ_OUTPUT_INVALID]");
    $finish;
  end
endmodule
