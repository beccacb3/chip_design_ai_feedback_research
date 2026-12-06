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

  integer k, n;
  reg got;

  task chk_cleared(input [255:0] where);
    begin
      if (outValid !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted (%0s)", where);
      if (outSamp !== 16'h0000)
        $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared (%0s)", where);
    end
  endtask

  // Drive reset for 'cyc' cycles, optionally with active inputs (reset must win)
  task do_reset(input integer cyc, input reg busy);
    begin
      @(negedge clock);
      reset = 1;
      inValid = busy; inPCM = 4'h7;
      inStateLoad = busy; inPredictSamp = 16'h4321; inStepIndex = 7'd30;
      for (k = 0; k < cyc; k = k + 1) begin
        @(negedge clock);
        chk_cleared("during reset");
      end
      reset = 0; inValid = 0; inStateLoad = 0;
    end
  endtask

  // Put the decoder into a non-zero state using legal operations
  task dirty_state;
    begin
      @(negedge clock);
      inPredictSamp = 16'h1234; inStepIndex = 7'd40; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      for (n = 0; n < 4; n = n + 1) begin
        inPCM = 4'h7; inValid = 1;
        @(negedge clock);
      end
      inValid = 0;
      repeat (4) @(negedge clock);
    end
  endtask

  // After reset with no input, state must stay cleared (no outputs appear)
  task idle_check;
    begin
      for (k = 0; k < 6; k = k + 1) begin
        @(negedge clock);
        chk_cleared("idle after reset");
      end
    end
  endtask

  // Decode still operates after reset: an output eventually becomes valid
  task decode_alive;
    begin
      got = 0;
      @(negedge clock);
      inPCM = 4'h7; inValid = 1;
      @(negedge clock);
      inValid = 0;
      for (k = 0; k < 8; k = k + 1) begin
        if (outValid === 1'b1) got = 1;
        @(negedge clock);
      end
      if (!got) $fatal(1, "FAIL: [REQ_RESET_INIT] no output produced after reset");
    end
  endtask

  initial begin
    // reset_asserted from power-up
    do_reset(3, 0);
    idle_check;
    // reset after dirtying state
    dirty_state;
    do_reset(2, 0);
    idle_check;
    // reset applied while inputs active
    dirty_state;
    do_reset(2, 1);
    idle_check;
    // reset mid-stream
    @(negedge clock);
    inPCM = 4'h5; inValid = 1;
    @(negedge clock);
    do_reset(2, 0);
    idle_check;
    // still functional after reset
    decode_alive;
    // reset again after decode
    do_reset(1, 0);
    idle_check;
    $display("PASS: [REQ_RESET_INIT]");
    $finish;
  end
endmodule
