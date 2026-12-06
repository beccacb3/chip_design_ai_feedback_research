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

// ===== Requirement Group: REQ_PREDICTOR_UPDATE =====
module tb_REQ_PREDICTOR_UPDATE;
    reg __req_done = 1'b0;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;
  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));
  always #5 clock=~clock;

  integer tbl [0:88];
  initial begin
    tbl[0]=7;tbl[1]=8;tbl[2]=9;tbl[3]=10;tbl[4]=11;tbl[5]=12;tbl[6]=13;tbl[7]=14;
    tbl[8]=16;tbl[9]=17;tbl[10]=19;tbl[11]=21;tbl[12]=23;tbl[13]=25;tbl[14]=28;
    tbl[15]=31;tbl[16]=34;tbl[17]=37;tbl[18]=41;tbl[19]=45;tbl[20]=50;tbl[21]=55;
    tbl[22]=60;tbl[23]=66;tbl[24]=73;tbl[25]=80;tbl[26]=88;tbl[27]=97;tbl[28]=107;
    tbl[29]=118;tbl[30]=130;tbl[31]=143;tbl[32]=157;tbl[33]=173;tbl[34]=190;
    tbl[35]=209;tbl[36]=230;tbl[37]=253;tbl[38]=279;tbl[39]=307;tbl[40]=337;
    tbl[41]=371;tbl[42]=408;tbl[43]=449;tbl[44]=494;tbl[45]=544;tbl[46]=598;
    tbl[47]=658;tbl[48]=724;tbl[49]=796;tbl[50]=876;tbl[51]=963;tbl[52]=1060;
    tbl[53]=1166;tbl[54]=1282;tbl[55]=1411;tbl[56]=1552;tbl[57]=1707;tbl[58]=1878;
    tbl[59]=2066;tbl[60]=2272;tbl[61]=2499;tbl[62]=2749;tbl[63]=3024;tbl[64]=3327;
    tbl[65]=3660;tbl[66]=4026;tbl[67]=4428;tbl[68]=4871;tbl[69]=5358;tbl[70]=5894;
    tbl[71]=6484;tbl[72]=7132;tbl[73]=7845;tbl[74]=8630;tbl[75]=9493;tbl[76]=10442;
    tbl[77]=11487;tbl[78]=12635;tbl[79]=13899;tbl[80]=15289;tbl[81]=16818;
    tbl[82]=18500;tbl[83]=20350;tbl[84]=22385;tbl[85]=24623;tbl[86]=27086;
    tbl[87]=29794;tbl[88]=32767;
  end

  // load state, run one sample, check output (+/-1 tolerance)
  task automatic check(input integer p, input integer i, input [3:0] c, input integer exact_sat);
    integer step, e8, fl, lo, hi, n, got, o;
    reg [15:0] pv;
    reg [6:0] iv;
    begin
      pv = p; iv = i;
      @(negedge clock);
      inStateLoad=1; inValid=0; inPredictSamp=pv; inStepIndex=iv;
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
      step = tbl[i];
      e8 = step*(2*c[2:0]+1);
      if (c[3]) e8 = p*8 - e8; else e8 = p*8 + e8;
      fl = e8 >>> 3;
      lo = fl-1; hi = fl+1;
      if (lo>32767) lo=32767;
      if (hi>32767) hi=32767;
      if (lo<-32768) lo=-32768;
      if (hi<-32768) hi=-32768;
      if (exact_sat==1 && (lo!=32767 || hi!=32767))
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] tb error: not positive overflow case"); end
      if (exact_sat==2 && (lo!=-32768 || hi!=-32768))
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] tb error: not negative overflow case"); end
      inPCM=c; inValid=1;
      @(negedge clock);
      inValid=0;
      got=0;
      for(n=0;n<6 && !got;n=n+1) begin
        if(outValid) got=1; else @(negedge clock);
      end
      if(!got) begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted"); end
      o = $signed(outSamp);
      if (o<lo || o>hi)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outSamp mismatch pred=%0d idx=%0d code=%0d exp=[%0d..%0d] got=%0d",p,i,c,lo,hi,o); end
      @(negedge clock);
      @(negedge clock);
    end
  endtask

  integer k, rp, ri;
  reg [3:0] rc;
  initial begin
    repeat(3) @(negedge clock);
    reset=0;
    // normal
    for(k=0;k<16;k=k+1) check(0,0,k[3:0],0);
    for(k=0;k<16;k=k+1) check(1000,20,k[3:0],0);
    for(k=0;k<16;k=k+1) check(-5000,50,k[3:0],0);
    // positive overflow (exact saturation)
    check(32000,60,4'h7,1);
    check(32767,80,4'h7,1);
    check(30000,70,4'h6,1);
    check(32767,70,4'h7,1);
    check(32767,80,4'h0,0);
    // negative overflow (exact saturation)
    check(-32000,60,4'hF,2);
    check(-32768,80,4'hF,2);
    check(-30000,70,4'hE,2);
    check(-32768,70,4'hF,2);
    check(-32768,80,4'h8,0);
    // near-boundary normal
    check(32767,10,4'h8,0);
    check(-32768,10,4'h0,0);
    check(32000,20,4'h3,0);
    check(-32000,20,4'hB,0);
    // random (idx <= 80)
    for(k=0;k<150;k=k+1) begin
      rp = ($urandom%65536) - 32768;
      ri = $urandom%81;
      rc = $urandom;
      check(rp,ri,rc,0);
    end
    $display("PASS: [REQ_PREDICTOR_UPDATE]");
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

// ===== Requirement Group: REQ_PREDICTION_CORRECTION =====
module tb_REQ_PREDICTION_CORRECTION;
    reg __req_done = 1'b0;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock=~clock;

  // Load state, idle, send one code, capture first valid output.
  task run(input integer p, input integer s, input [3:0] c, output integer o);
    integer n, w;
    reg got;
    reg [15:0] p16;
    reg [6:0] s7;
    begin
      p16 = p; s7 = s;
      @(negedge clock);
      inPredictSamp = p16; inStepIndex = s7; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      repeat (4) @(negedge clock);
      w = 0;
      while (!inReady && w < 20) begin @(negedge clock); w = w + 1; end
      if (!inReady) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] inReady never asserted"); end
      inPCM = c; inValid = 1;
      got = 0; o = 0;
      for (n = 0; n < 10 && !got; n = n + 1) begin
        @(posedge clock);
        #1;
        if (outValid) begin
          got = 1;
          o = $signed(outSamp);
        end
        if (n == 0) begin
          @(negedge clock);
          inValid = 0;
        end
      end
      inValid = 0;
      if (!got) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] no outValid for code %h", c); end
      repeat (3) @(negedge clock);
    end
  endtask

  integer ps [0:2];
  integer ss [0:4];
  integer k, i, m;
  integer oa, os, diff, diffsub, prev, prevs, dd;

  initial begin
    ps[0]=0; ps[1]=10000; ps[2]=-10000;
    ss[0]=0; ss[1]=10; ss[2]=30; ss[3]=50; ss[4]=70;
    repeat (3) @(negedge clock);
    reset = 0;
    @(negedge clock);

    for (k = 0; k < 3; k = k + 1)
      for (i = 0; i < 5; i = i + 1) begin
        prev = 0; prevs = 0;
        for (m = 0; m < 8; m = m + 1) begin
          // sign=0: add difference
          run(ps[k], ss[i], m[3:0], oa);
          diff = oa - ps[k];
          if (diff < 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add decreased predictor p=%0d s=%0d c=%0d out=%0d", ps[k], ss[i], m, oa); end
          if (diff < prev)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add diff not monotonic p=%0d s=%0d c=%0d", ps[k], ss[i], m); end
          prev = diff;
          // sign=1: subtract difference
          run(ps[k], ss[i], {1'b1, m[2:0]}, os);
          diffsub = ps[k] - os;
          if (diffsub < 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] subtract increased predictor p=%0d s=%0d c=%0d out=%0d", ps[k], ss[i], m, os); end
          if (diffsub < prevs)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] sub diff not monotonic p=%0d s=%0d c=%0d", ps[k], ss[i], m); end
          prevs = diffsub;
          // magnitudes must match within rounding of 1 LSB
          dd = diff - diffsub;
          if (dd < 0) dd = -dd;
          if (dd > 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add/sub magnitude mismatch p=%0d s=%0d c=%0d add_diff=%0d sub_diff=%0d", ps[k], ss[i], m, diff, diffsub); end
          if (ss[i] >= 30 && m == 7 && (diff == 0 || diffsub == 0))
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] zero difference for large step p=%0d s=%0d", ps[k], ss[i]); end
        end
      end

    // Saturation (output fits 16 bits)
    run(32000, 80, 4'h7, oa);
    if (oa !== 32767)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] positive overflow not clamped got %0d", oa); end
    run(-32000, 80, 4'hF, os);
    if (os !== -32768)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] negative overflow not clamped got %0d", os); end

    $display("PASS: [REQ_PREDICTION_CORRECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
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

// ===== Requirement Group: REQ_OUTPUT_GENERATION =====
module tb_REQ_OUTPUT_GENERATION;
    reg __req_done = 1'b0;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock = ~clock;

  integer steptab [0:88];
  integer deltab [0:7];
  integer pred, idx;
  integer nsatpos=0, nsatneg=0, nnorm=0;

  initial begin
    steptab[0]=7; steptab[1]=8; steptab[2]=9; steptab[3]=10; steptab[4]=11;
    steptab[5]=12; steptab[6]=13; steptab[7]=14; steptab[8]=16; steptab[9]=17;
    steptab[10]=19; steptab[11]=21; steptab[12]=23; steptab[13]=25; steptab[14]=28;
    steptab[15]=31; steptab[16]=34; steptab[17]=37; steptab[18]=41; steptab[19]=45;
    steptab[20]=50; steptab[21]=55; steptab[22]=60; steptab[23]=66; steptab[24]=73;
    steptab[25]=80; steptab[26]=88; steptab[27]=97; steptab[28]=107; steptab[29]=118;
    steptab[30]=130; steptab[31]=143; steptab[32]=157; steptab[33]=173; steptab[34]=190;
    steptab[35]=209; steptab[36]=230; steptab[37]=253; steptab[38]=279; steptab[39]=307;
    steptab[40]=337; steptab[41]=371; steptab[42]=408; steptab[43]=449; steptab[44]=494;
    steptab[45]=544; steptab[46]=598; steptab[47]=658; steptab[48]=724; steptab[49]=796;
    steptab[50]=876; steptab[51]=963; steptab[52]=1060; steptab[53]=1166; steptab[54]=1282;
    steptab[55]=1411; steptab[56]=1552; steptab[57]=1707; steptab[58]=1878; steptab[59]=2066;
    steptab[60]=2272; steptab[61]=2499; steptab[62]=2749; steptab[63]=3024; steptab[64]=3327;
    steptab[65]=3660; steptab[66]=4026; steptab[67]=4428; steptab[68]=4871; steptab[69]=5358;
    steptab[70]=5894; steptab[71]=6484; steptab[72]=7132; steptab[73]=7845; steptab[74]=8630;
    steptab[75]=9493; steptab[76]=10442; steptab[77]=11487; steptab[78]=12635; steptab[79]=13899;
    steptab[80]=15289; steptab[81]=16818; steptab[82]=18500; steptab[83]=20350; steptab[84]=22385;
    steptab[85]=24623; steptab[86]=27086; steptab[87]=29794; steptab[88]=32767;
    deltab[0]=-1; deltab[1]=-1; deltab[2]=-1; deltab[3]=-1;
    deltab[4]=2; deltab[5]=4; deltab[6]=6; deltab[7]=8;
  end

  task load(input integer p, input integer i);
    begin
      @(negedge clock);
      inPredictSamp = p[15:0]; inStepIndex = i[6:0]; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      pred = p; idx = i;
      repeat (3) @(negedge clock);
    end
  endtask

  task send(input [3:0] c);
    integer step, diff, exp_raw, got, err, w;
    reg found;
    begin
      step = steptab[idx];
      diff = step >>> 3;
      if (c[0]) diff = diff + (step >>> 2);
      if (c[1]) diff = diff + (step >>> 1);
      if (c[2]) diff = diff + step;
      if (c[3]) exp_raw = pred - diff; else exp_raw = pred + diff;
      idx = idx + deltab[c[2:0]];
      if (idx < 0) idx = 0;
      if (idx > 88) idx = 88;
      @(negedge clock);
      inPCM = c; inValid = 1;
      @(posedge clock);
      while (!inReady) @(posedge clock);
      @(negedge clock);
      inValid = 0;
      found = 0; w = 0;
      while (!found && w < 12) begin
        if (outValid === 1'b1) found = 1;
        else begin @(negedge clock); w = w + 1; end
      end
      if (!found) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid never asserted"); end
      got = $signed(outSamp);
      if (exp_raw > 32769) begin
        if (outSamp !== 16'h7fff)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] positive overflow not saturated: got %0d exp_raw %0d", got, exp_raw); end
        nsatpos = nsatpos + 1;
        pred = 32767;
      end else if (exp_raw < -32770) begin
        if (outSamp !== 16'h8000)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] negative overflow not saturated: got %0d exp_raw %0d", got, exp_raw); end
        nsatneg = nsatneg + 1;
        pred = -32768;
      end else begin
        err = got - exp_raw;
        if (err < 0) err = -err;
        if (exp_raw > 32767 || exp_raw < -32768) begin
          if (err > 2 && !(got == 32767 || got == -32768))
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] borderline out %0d exp %0d", got, exp_raw); end
        end else if (err > 2)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] out %0d exp %0d", got, exp_raw); end
        nnorm = nnorm + 1;
        pred = got;
      end
      repeat (5) @(negedge clock);
    end
  endtask

  integer k;
  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    repeat (2) @(negedge clock);
    // normal outputs
    load(0, 20);
    send(4'h3); send(4'h5); send(4'hB); send(4'h9); send(4'h0); send(4'h7);
    load(-1000, 10);
    for (k = 0; k < 16; k = k + 1) send(k[3:0]);
    load(1234, 30);
    send(4'h2); send(4'hA); send(4'h1);
    // positive overflow (raw kept within 32768..65535), reload before each
    load(32767, 40); send(4'h7);
    load(32767, 40); send(4'h6);
    load(30000, 70); send(4'h7);
    load(30000, 70); send(4'h4);
    load(32000, 70); send(4'h5);
    load(20000, 80); send(4'h7);
    // negative overflow
    load(-32768, 60); send(4'hF);
    load(-30000, 80); send(4'hE);
    load(-32768, 40); send(4'hF);
    // normal again after saturation
    load(0, 30);
    send(4'h2); send(4'h1); send(4'hA);
    if (nsatpos == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] positive saturation not exercised"); end
    if (nnorm == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal output not exercised"); end
    $display("PASS: [REQ_OUTPUT_GENERATION]");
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

// ===== Requirement Group: REQ_STEP_SIZE_LOOKUP =====
module tb_REQ_STEP_SIZE_LOOKUP;
    reg __req_done = 1'b0;
  reg clock=0, reset=1;
  reg [3:0] inPCM=0;
  reg inValid=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  reg inStateLoad=0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock=~clock;

  integer tbl [0:88];
  integer ref88 [0:15];
  integer i, k, c, last_got;

  function integer stepof(input integer idx);
    if (idx<=88) stepof=tbl[idx]; else stepof=32767;
  endfunction

  // Run one decode from predictor 0 at step index idx; check against
  // exact value (2*mag+1)*step/8 within a rounding tolerance.
  task run(input integer idx, input [3:0] code);
    integer st, mag, sn, got, err, t;
    begin
      st=stepof(idx);
      mag=code[2:0];
      sn=(2*mag+1)*st;
      if (code[3]) sn=-sn;
      if (sn>32767*8) sn=32767*8;
      if (sn<-32768*8) sn=-32768*8;
      @(negedge clock);
      inStateLoad=1; inPredictSamp=0; inStepIndex=idx[6:0];
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
      inPCM=code; inValid=1;
      @(negedge clock);
      inValid=0;
      t=0;
      while (!outValid && t<10) begin @(negedge clock); t=t+1; end
      if (!outValid) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] outValid timeout idx=%0d",idx); end
      got=$signed(outSamp);
      err=8*got-sn;
      if (err<0) err=-err;
      if (err>24)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] idx=%0d code=%0d got %0d exact*8 %0d",idx,code,got,sn); end
      last_got=got;
      repeat(3) @(negedge clock);
    end
  endtask

  initial begin
    tbl[0]=7;tbl[1]=8;tbl[2]=9;tbl[3]=10;tbl[4]=11;tbl[5]=12;tbl[6]=13;tbl[7]=14;
    tbl[8]=16;tbl[9]=17;tbl[10]=19;tbl[11]=21;tbl[12]=23;tbl[13]=25;tbl[14]=28;
    tbl[15]=31;tbl[16]=34;tbl[17]=37;tbl[18]=41;tbl[19]=45;tbl[20]=50;tbl[21]=55;
    tbl[22]=60;tbl[23]=66;tbl[24]=73;tbl[25]=80;tbl[26]=88;tbl[27]=97;tbl[28]=107;
    tbl[29]=118;tbl[30]=130;tbl[31]=143;tbl[32]=157;tbl[33]=173;tbl[34]=190;
    tbl[35]=209;tbl[36]=230;tbl[37]=253;tbl[38]=279;tbl[39]=307;tbl[40]=337;
    tbl[41]=371;tbl[42]=408;tbl[43]=449;tbl[44]=494;tbl[45]=544;tbl[46]=598;
    tbl[47]=658;tbl[48]=724;tbl[49]=796;tbl[50]=876;tbl[51]=963;tbl[52]=1060;
    tbl[53]=1166;tbl[54]=1282;tbl[55]=1411;tbl[56]=1552;tbl[57]=1707;tbl[58]=1878;
    tbl[59]=2066;tbl[60]=2272;tbl[61]=2499;tbl[62]=2749;tbl[63]=3024;tbl[64]=3327;
    tbl[65]=3660;tbl[66]=4026;tbl[67]=4428;tbl[68]=4871;tbl[69]=5358;tbl[70]=5894;
    tbl[71]=6484;tbl[72]=7132;tbl[73]=7845;tbl[74]=8630;tbl[75]=9493;tbl[76]=10442;
    tbl[77]=11487;tbl[78]=12635;tbl[79]=13899;tbl[80]=15289;tbl[81]=16818;
    tbl[82]=18500;tbl[83]=20350;tbl[84]=22385;tbl[85]=24623;tbl[86]=27086;
    tbl[87]=29794;tbl[88]=32767;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);

    // all in-range indices, codes 0 and 3 (no saturation)
    for (i=0;i<=88;i=i+1) begin
      run(i,4'd0);
      run(i,4'd3);
    end
    // small indices with max magnitude and negative codes
    for (i=0;i<=20;i=i+1) begin
      run(i,4'd7);
      run(i,4'd15);
      run(i,4'd8);
    end
    // max index reference outputs for all codes
    for (c=0;c<16;c=c+1) begin
      run(88,c[3:0]);
      ref88[c]=last_got;
    end
    // out-of-range indices must behave like max step (exact match with idx 88)
    for (k=89;k<=127;k=k+(k<95?1:8)) begin
      for (c=0;c<16;c=c+1) begin
        run(k,c[3:0]);
        if (last_got!==ref88[c])
          begin if (!__req_done) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] idx=%0d code=%0d out-of-range got %0d, max-step ref %0d",k,c,last_got,ref88[c]); end
      end
    end
    run(127,4'd2);
    // intermediate with mixed codes
    run(40,4'd5); run(60,4'd13); run(50,4'd6); run(30,4'd10);
    $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_PREDICTOR_UPDATE u_REQ_PREDICTOR_UPDATE();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_DEQUANTIZATION u_REQ_DEQUANTIZATION();
    tb_REQ_PREDICTION_CORRECTION u_REQ_PREDICTION_CORRECTION();
    tb_REQ_INPUT_READY u_REQ_INPUT_READY();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();
    tb_REQ_STEP_SIZE_LOOKUP u_REQ_STEP_SIZE_LOOKUP();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_PREDICTOR_UPDATE.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_DEQUANTIZATION.__req_done && u_REQ_PREDICTION_CORRECTION.__req_done && u_REQ_INPUT_READY.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_OUTPUT_INVALID.__req_done && u_REQ_STEP_SIZE_LOOKUP.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
