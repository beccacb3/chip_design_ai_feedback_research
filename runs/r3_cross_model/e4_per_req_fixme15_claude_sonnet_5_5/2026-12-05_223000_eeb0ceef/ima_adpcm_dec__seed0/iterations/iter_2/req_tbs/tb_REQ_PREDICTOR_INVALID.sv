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

  ima_adpcm_dec dut(.clock(clock), .reset(reset), .inPCM(inPCM), .inValid(inValid),
    .inReady(inReady), .inPredictSamp(inPredictSamp), .inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad), .outSamp(outSamp), .outValid(outValid));

  always #5 clock = ~clock;

  reg [15:0] held;
  integer i;

  task idle_cycle;
    begin
      @(negedge clock);
      inValid = 0; inStateLoad = 0; reset = 0;
      inPCM = $random;
      @(posedge clock);
      #1;
    end
  endtask

  task idle_check(input integer n);
    integer k;
    begin
      // first idle cycle lets predValid clear
      idle_cycle;
      held = outSamp;
      for (k = 0; k < n; k = k + 1) begin
        idle_cycle;
        if (outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid not low during idle");
        if (outSamp !== held)
          $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outSamp changed during idle");
      end
    end
  endtask

  task send(input [3:0] c);
    begin
      @(negedge clock);
      inPCM = c; inValid = 1; inStateLoad = 0; reset = 0;
      @(posedge clock);
      #1;
    end
  endtask

  initial begin
    @(negedge clock);
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    reset = 0;
    // load state
    inPredictSamp = 16'h1000; inStepIndex = 7'd20; inStateLoad = 1;
    @(negedge clock);
    inStateLoad = 0;
    idle_check(5);

    for (i = 0; i < 8; i = i + 1) begin
      send(i[3:0] * 2 + 1);
      send(i[3:0]);
      idle_check(4);
    end

    // random idle with changing data inputs
    for (i = 0; i < 20; i = i + 1) begin
      inPredictSamp = $random;
      inStepIndex = $random;
      idle_cycle;
      if (outValid !== 1'b0)
        $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid high with no valid input");
    end

    $display("PASS: [REQ_PREDICTOR_INVALID]");
    $finish;
  end
endmodule
