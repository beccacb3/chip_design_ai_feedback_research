`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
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
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not cleared during reset"); end
        if (outSamp !== 16'd0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared during reset"); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] output count mismatch run %0d: %0d", tag, cnt); end
      for (k = 0; k < NCODES; k = k + 1)
        if (runSeq[k] !== refSeq[k])
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] run %0d idx %0d got %h exp %h (state not reset)",
                 tag, k, runSeq[k], refSeq[k]); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted without input after reset"); end
    end

    // Reference: known state loaded legally (predictor 0, step index 0)
    load_state(16'd0, 7'd0);
    run_codes;
    if (cnt !== NCODES)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] reference run output count %0d", cnt); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid set after reset with inValid held in reset"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATE_LOAD =====
module tb_REQ_STATE_LOAD;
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

  integer stepTab [0:88];
  initial begin
    stepTab[0]=7; stepTab[1]=8; stepTab[2]=9; stepTab[3]=10; stepTab[4]=11;
    stepTab[5]=12; stepTab[6]=13; stepTab[7]=14; stepTab[8]=16; stepTab[9]=17;
    stepTab[10]=19; stepTab[11]=21; stepTab[12]=23; stepTab[13]=25; stepTab[14]=28;
    stepTab[15]=31; stepTab[16]=34; stepTab[17]=37; stepTab[18]=41; stepTab[19]=45;
    stepTab[20]=50; stepTab[21]=55; stepTab[22]=60; stepTab[23]=66; stepTab[24]=73;
    stepTab[25]=80; stepTab[26]=88; stepTab[27]=97; stepTab[28]=107; stepTab[29]=118;
    stepTab[30]=130; stepTab[31]=143; stepTab[32]=157; stepTab[33]=173; stepTab[34]=190;
    stepTab[35]=209; stepTab[36]=230; stepTab[37]=253; stepTab[38]=279; stepTab[39]=307;
    stepTab[40]=337; stepTab[41]=371; stepTab[42]=408; stepTab[43]=449; stepTab[44]=494;
    stepTab[45]=544; stepTab[46]=598; stepTab[47]=658; stepTab[48]=724; stepTab[49]=796;
    stepTab[50]=876; stepTab[51]=963; stepTab[52]=1060; stepTab[53]=1166; stepTab[54]=1282;
    stepTab[55]=1411; stepTab[56]=1552; stepTab[57]=1707; stepTab[58]=1878; stepTab[59]=2066;
    stepTab[60]=2272; stepTab[61]=2499; stepTab[62]=2749; stepTab[63]=3024; stepTab[64]=3327;
    stepTab[65]=3660; stepTab[66]=4026; stepTab[67]=4428; stepTab[68]=4871; stepTab[69]=5358;
    stepTab[70]=5894; stepTab[71]=6484; stepTab[72]=7132; stepTab[73]=7845; stepTab[74]=8630;
    stepTab[75]=9493; stepTab[76]=10442; stepTab[77]=11487; stepTab[78]=12635; stepTab[79]=13899;
    stepTab[80]=15289; stepTab[81]=16818; stepTab[82]=18500; stepTab[83]=20350; stepTab[84]=22385;
    stepTab[85]=24623; stepTab[86]=27086; stepTab[87]=29794; stepTab[88]=32767;
  end

  // Expected output: predictor held at x8 scale (pred<<3), diff at x8 scale
  // d8 = step*(2*mag+1); output = (pred8 +/- d8) >>> 3, clamped to 16 bits.
  function integer expv(input integer pred, input integer idx, input [3:0] c);
    integer st, d8, mag, p8, r;
    begin
      st = stepTab[idx];
      mag = c[2:0];
      d8 = st * (2*mag + 1);
      p8 = pred * 8;
      r = c[3] ? (p8 - d8) : (p8 + d8);
      r = r >>> 3;
      if (r > 32767) r = 32767;
      if (r < -32768) r = -32768;
      expv = r;
    end
  endfunction

  task load(input [15:0] p, input [6:0] idx, input withValid);
    begin
      @(negedge clock);
      inPredictSamp = p; inStepIndex = idx; inStateLoad = 1; inValid = withValid;
      inPCM = 4'h0;
      @(negedge clock);
      inStateLoad = 0; inValid = 0;
    end
  endtask

  task decode_check(input integer pred, input integer idx, input [3:0] c);
    integer e, got, k, diff;
    reg seen;
    begin
      e = expv(pred, idx, c);
      seen = 0;
      @(negedge clock);
      inPCM = c; inValid = 1;
      for (k = 0; k < 8 && !seen; k = k + 1) begin
        @(posedge clock);
        #1;
        if (outValid) begin
          seen = 1;
          got = $signed(outSamp);
          diff = got - e;
          if (diff > 1 || diff < -1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] pred=%0d idx=%0d code=%0d exp=%0d got=%0d", pred, idx, c, e, got); end
        end
        if (k == 0) begin
          @(negedge clock);
          inValid = 0;
        end
      end
      if (!seen)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] no outValid after decode"); end
      inValid = 0;
      repeat (4) @(negedge clock);
    end
  endtask

  integer i, j, m;
  integer preds [0:7];
  integer idxs [0:4];
  reg signed [15:0] ps;
  reg [6:0] is;
  reg seen2;

  initial begin
    preds[0]=1000; preds[1]=-1000; preds[2]=0; preds[3]=12000;
    preds[4]=-12000; preds[5]=1; preds[6]=-1; preds[7]=30000;
    idxs[0]=0; idxs[1]=20; idxs[2]=40; idxs[3]=10; idxs[4]=60;
    repeat (3) @(posedge clock);
    @(negedge clock); reset = 0;
    repeat (2) @(negedge clock);

    for (i = 0; i < 8; i = i + 1)
      for (j = 0; j < 5; j = j + 1) begin
        ps = preds[i];
        is = idxs[j];
        for (m = 0; m < 3; m = m + 1) begin
          load(ps, is, 0);
          case (m)
            0: decode_check(preds[i], idxs[j], 4'h0);
            1: decode_check(preds[i], idxs[j], 4'h9);
            default: decode_check(preds[i], idxs[j], 4'h3);
          endcase
        end
      end

    // load priority over valid: input must not be decoded during load
    load(16'd500, 7'd30, 0);
    load(16'd2000, 7'd20, 1);
    seen2 = 0;
    repeat (6) begin
      @(posedge clock); #1;
      if (outValid) seen2 = 1;
    end
    if (seen2)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid asserted when load had priority over inValid"); end
    decode_check(2000, 20, 4'h5);

    // reload after a decode replaces state
    load(16'd100, 7'd5, 0);
    decode_check(100, 5, 4'h7);
    load(-16'sd300, 7'd25, 0);
    decode_check(-300, 25, 4'hA);

    $display("PASS: [REQ_STATE_LOAD]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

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

  ima_adpcm_dec dut(.clock(clock), .reset(reset), .inPCM(inPCM), .inValid(inValid),
    .inReady(inReady), .inPredictSamp(inPredictSamp), .inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad), .outSamp(outSamp), .outValid(outValid));

  always #5 clock = ~clock;

  integer i, k;
  reg seen;

  task idle_check(input integer n);
    integer j;
    begin
      // allow pipeline to settle
      for (j = 0; j < 3; j = j + 1) @(negedge clock);
      for (j = 0; j < n; j = j + 1) begin
        inPCM = $random;
        if (outValid !== 1'b0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid not low during idle (no valid input)"); end
        @(negedge clock);
      end
    end
  endtask

  initial begin
    @(negedge clock);
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    reset = 0;
    inStateLoad = 1;
    inPredictSamp = 16'h0100;
    inStepIndex = 7'd10;
    @(negedge clock);
    inStateLoad = 0;
    @(negedge clock);
    idle_check(8);

    for (k = 0; k < 3; k = k + 1) begin
      seen = 0;
      for (i = 0; i < 6; i = i + 1) begin
        inValid = 1;
        inPCM = i + k;
        @(negedge clock);
        if (outValid === 1'b1) seen = 1;
      end
      inValid = 0;
      for (i = 0; i < 3; i = i + 1) begin
        @(negedge clock);
        if (outValid === 1'b1) seen = 1;
      end
      if (!seen)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid never asserted for valid inputs"); end
      idle_check(10);
    end

    // single valid sample then idle
    inValid = 1; inPCM = 4'h9;
    @(negedge clock);
    inValid = 0;
    idle_check(10);

    $display("PASS: [REQ_PREDICTOR_INVALID]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEQUANTIZATION =====
module tb_REQ_DEQUANTIZATION;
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

  // Real IMA step values, only indices whose step is a multiple of 8
  // (the DUT keeps 3 fractional bits, so the result is then exact).
  function integer stepof(input integer idx);
    case (idx)
      1:  stepof = 8;
      8:  stepof = 16;
      26: stepof = 88;
      42: stepof = 408;
      45: stepof = 544;
      56: stepof = 1552;
      60: stepof = 2272;
      default: stepof = 8;
    endcase
  endfunction

  task run(input integer idx, input integer pred, input [3:0] code);
    integer step, diff, exp, k, mag;
    reg got;
    reg signed [15:0] s;
    reg [15:0] predv;
    reg [6:0] idxv;
    begin
      step = stepof(idx);
      mag = code[2:0];
      // diff = step/8 * (2*mag+1) = step>>3 + weighted step terms
      diff = (step >>> 3) + ((mag & 1) ? (step >>> 2) : 0)
           + ((mag & 2) ? (step >>> 1) : 0) + ((mag & 4) ? step : 0);
      exp = code[3] ? pred - diff : pred + diff;
      predv = pred;
      idxv = idx;
      @(negedge clock);
      reset = 1; inValid = 0; inStateLoad = 0;
      @(negedge clock);
      @(negedge clock);
      reset = 0;
      inPredictSamp = predv;
      inStepIndex = idxv;
      inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      @(negedge clock);
      @(negedge clock);
      @(negedge clock);
      inPCM = code;
      inValid = 1;
      got = 0;
      for (k = 0; k < 12 && !got; k = k + 1) begin
        @(posedge clock);
        #1;
        if (outValid) got = 1;
        @(negedge clock);
        inValid = 0;
      end
      if (!got)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEQUANTIZATION] outValid never asserted code=%0d", code); end
      s = outSamp;
      if ($signed(s) !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEQUANTIZATION] idx=%0d step=%0d code=%0d exp=%0d got=%0d",
               idx, step, code, exp, $signed(s)); end
      inValid = 0;
    end
  endtask

  integer c, i;
  integer idxs [0:6];
  initial begin
    idxs[0] = 1;  idxs[1] = 8;  idxs[2] = 26; idxs[3] = 42;
    idxs[4] = 45; idxs[5] = 56; idxs[6] = 60;
    for (i = 0; i < 7; i = i + 1)
      for (c = 0; c < 16; c = c + 1)
        run(idxs[i], 10000, c[3:0]);
    $display("PASS: [REQ_DEQUANTIZATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #5000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEQUANTIZATION] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_INPUT_READY =====
module tb_REQ_INPUT_READY;
    reg __req_done = 1'b0;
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
  integer seen_notready;
  integer seen_ready_after;

  task tick;
    begin
      @(negedge clock);
    end
  endtask

  // Check inReady is consistent with the internal predictor-valid flag
  task chk;
    begin
      if (^inReady === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady is X/Z"); end
      if (inReady !== !dut.predValid)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady does not match !predValid"); end
      if (inReady === 1'b0) seen_notready = seen_notready + 1;
      else if (seen_notready > 0) seen_ready_after = seen_ready_after + 1;
    end
  endtask

  initial begin
    seen_notready = 0;
    seen_ready_after = 0;
    tick; tick;
    reset = 0;
    tick;
    // ready_when_no_predictor: after reset, nothing loaded
    for (i = 0; i < 4; i = i + 1) begin
      if (inReady !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 when no predictor after reset"); end
      chk;
      tick;
    end
    // load state, then observe
    inPredictSamp = 16'h0100; inStepIndex = 7'd10; inStateLoad = 1;
    tick;
    inStateLoad = 0;
    for (i = 0; i < 6; i = i + 1) begin
      chk;
      tick;
    end
    // gapped inputs
    for (i = 0; i < 8; i = i + 1) begin
      inPCM = i[3:0] + 4'd1;
      inValid = 1;
      tick;
      chk;
      inValid = 0;
      tick;
      chk;
    end
    // consecutive inputs
    inValid = 1;
    for (i = 0; i < 16; i = i + 1) begin
      inPCM = i[3:0];
      tick;
      chk;
    end
    inValid = 0;
    for (i = 0; i < 4; i = i + 1) begin
      tick;
      chk;
    end
    // state load while running
    inPredictSamp = 16'h7000; inStepIndex = 7'd40; inStateLoad = 1;
    tick;
    inStateLoad = 0;
    for (i = 0; i < 4; i = i + 1) begin
      chk;
      tick;
    end
    // reset mid-stream returns to ready
    inValid = 1; inPCM = 4'h5;
    tick;
    reset = 1; inValid = 0;
    tick; tick;
    reset = 0;
    tick;
    if (inReady !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 after reset (no predictor)"); end
    chk;
    if (seen_notready == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never deasserted while predictor valid"); end
    if (seen_ready_after == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never returned high after predictor consumed"); end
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
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid set while no predictor/input activity"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_DEQUANTIZATION u_REQ_DEQUANTIZATION();
    tb_REQ_INPUT_READY u_REQ_INPUT_READY();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_DEQUANTIZATION.__req_done && u_REQ_INPUT_READY.__req_done && u_REQ_OUTPUT_INVALID.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
