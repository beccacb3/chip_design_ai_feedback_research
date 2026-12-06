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

  localparam NCODES = 8;
  reg [3:0] codes [0:NCODES-1];
  reg [15:0] refSeq [0:NCODES-1];
  reg [15:0] runSeq [0:NCODES-1];
  integer i, k, cnt;

  task do_reset(input integer cycles, input drive_valid);
    integer j;
    begin
      @(negedge clock);
      reset = 1; inValid = drive_valid; inPCM = 4'h7; inStateLoad = 0;
      for (j = 0; j < cycles; j = j + 1) begin
        @(negedge clock);
        if (outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not cleared during reset");
        if (outSamp !== 16'd0)
          $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared during reset");
      end
      reset = 0; inValid = 0;
    end
  endtask

  task load_state(input [15:0] p, input [6:0] s);
    begin
      @(negedge clock);
      inPredictSamp = p; inStepIndex = s; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      repeat (2) @(negedge clock);
    end
  endtask

  // Send codes one per transaction; collect outputs into runSeq
  task run_codes;
    integer n, w;
    begin
      cnt = 0;
      for (n = 0; n < NCODES; n = n + 1) begin
        @(negedge clock);
        inPCM = codes[n]; inValid = 1;
        @(negedge clock);
        inValid = 0;
        for (w = 0; w < 6; w = w + 1) begin
          if (outValid === 1'b1 && cnt < NCODES) begin
            runSeq[cnt] = outSamp; cnt = cnt + 1;
          end
          if (w < 5) @(negedge clock);
        end
      end
    end
  endtask

  task dirty_state;
    begin
      load_state(16'h5A5A, 7'd60);
      for (i = 0; i < 4; i = i + 1) begin
        @(negedge clock);
        inPCM = 4'h7; inValid = 1;
        @(negedge clock);
        inValid = 0;
      end
      repeat (3) @(negedge clock);
    end
  endtask

  task compare_to_ref(input integer tag);
    begin
      if (cnt !== NCODES)
        $fatal(1, "FAIL: [REQ_RESET_INIT] output count mismatch run %0d: %0d", tag, cnt);
      for (k = 0; k < NCODES; k = k + 1)
        if (runSeq[k] !== refSeq[k])
          $fatal(1, "FAIL: [REQ_RESET_INIT] run %0d idx %0d got %h exp %h (state not reset)",
                 tag, k, runSeq[k], refSeq[k]);
    end
  endtask

  initial begin
    codes[0]=4'h4; codes[1]=4'h0; codes[2]=4'h7; codes[3]=4'hF;
    codes[4]=4'h3; codes[5]=4'h7; codes[6]=4'h9; codes[7]=4'h2;

    // Initial reset to reach a known state
    do_reset(2, 0);
    repeat (2) begin
      @(negedge clock);
      if (outValid !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted without input after reset");
    end

    // Reference: known state loaded legally (predictor 0, step index 0)
    load_state(16'd0, 7'd0);
    run_codes;
    if (cnt !== NCODES)
      $fatal(1, "FAIL: [REQ_RESET_INIT] reference run output count %0d", cnt);
    for (k = 0; k < NCODES; k = k + 1) refSeq[k] = runSeq[k];

    // Dirty state, reset, then compare
    dirty_state;
    do_reset(2, 0);
    run_codes;
    compare_to_ref(1);

    // Dirty again, reset with inValid held during reset
    dirty_state;
    do_reset(3, 1);
    @(negedge clock);
    if (outValid !== 1'b0)
      $fatal(1, "FAIL: [REQ_RESET_INIT] outValid set after reset with inValid held in reset");
    run_codes;
    compare_to_ref(2);

    // Reset mid-stream (right after a code is sent)
    load_state(16'h7000, 7'd80);
    @(negedge clock);
    inPCM = 4'h6; inValid = 1;
    @(negedge clock);
    inValid = 0;
    do_reset(2, 0);
    run_codes;
    compare_to_ref(3);

    $display("PASS: [REQ_RESET_INIT]");
    $finish;
  end
endmodule
