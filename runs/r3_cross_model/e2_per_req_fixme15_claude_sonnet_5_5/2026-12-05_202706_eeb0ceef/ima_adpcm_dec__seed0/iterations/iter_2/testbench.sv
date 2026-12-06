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

  integer k, n;
  reg got;

  task chk_cleared(input [255:0] where);
    begin
      if (outValid !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted (%0s)", where); end
      if (outSamp !== 16'h0000)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared (%0s)", where); end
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
      if (!got) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] no output produced after reset"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATE_LOAD =====
module tb_REQ_STATE_LOAD;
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

  integer steptab [0:88];
  integer i;

  initial begin
    steptab[0]=7;steptab[1]=8;steptab[2]=9;steptab[3]=10;steptab[4]=11;steptab[5]=12;steptab[6]=13;steptab[7]=14;
    steptab[8]=16;steptab[9]=17;steptab[10]=19;steptab[11]=21;steptab[12]=23;steptab[13]=25;steptab[14]=28;steptab[15]=31;
    steptab[16]=34;steptab[17]=37;steptab[18]=41;steptab[19]=45;steptab[20]=50;steptab[21]=55;steptab[22]=60;steptab[23]=66;
    steptab[24]=73;steptab[25]=80;steptab[26]=88;steptab[27]=97;steptab[28]=107;steptab[29]=118;steptab[30]=130;steptab[31]=143;
    steptab[32]=157;steptab[33]=173;steptab[34]=190;steptab[35]=209;steptab[36]=230;steptab[37]=253;steptab[38]=279;steptab[39]=307;
    steptab[40]=337;steptab[41]=371;steptab[42]=408;steptab[43]=449;steptab[44]=494;steptab[45]=544;steptab[46]=598;steptab[47]=658;
    steptab[48]=724;steptab[49]=796;steptab[50]=876;steptab[51]=963;steptab[52]=1060;steptab[53]=1166;steptab[54]=1282;steptab[55]=1411;
    steptab[56]=1552;steptab[57]=1707;steptab[58]=1878;steptab[59]=2066;steptab[60]=2272;steptab[61]=2499;steptab[62]=2749;steptab[63]=3024;
    steptab[64]=3327;steptab[65]=3660;steptab[66]=4026;steptab[67]=4428;steptab[68]=4871;steptab[69]=5358;steptab[70]=5894;steptab[71]=6484;
    steptab[72]=7132;steptab[73]=7845;steptab[74]=8630;steptab[75]=9493;steptab[76]=10442;steptab[77]=11487;steptab[78]=12635;steptab[79]=13899;
    steptab[80]=15289;steptab[81]=16818;steptab[82]=18500;steptab[83]=20350;steptab[84]=22385;steptab[85]=24623;steptab[86]=27086;steptab[87]=29794;steptab[88]=32767;
  end

  task fail(input [1023:0] msg);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %0s", msg); end
  endtask

  // Load state (optionally with inValid high, junk code), check load cycle
  // produces no output, then decode one code and check result.
  task run(input [15:0] ps, input [6:0] si, input [3:0] code, input withvalid);
    integer step, diff, exp, d, t;
    reg got;
    begin
      @(negedge clock);
      inStateLoad=1; inPredictSamp=ps; inStepIndex=si;
      inValid=withvalid; inPCM=4'hF;
      @(negedge clock);
      inStateLoad=0; inValid=0;
      // predictor valid cleared by load: no output valid after load edge
      if (outValid !== 1'b0) fail("outValid asserted after state load (predValid not cleared / load not prioritized)");
      @(negedge clock);
      if (outValid !== 1'b0) fail("outValid asserted without input after load");
      step=steptab[si];
      diff=step>>3;
      if(code[0]) diff=diff+(step>>2);
      if(code[1]) diff=diff+(step>>1);
      if(code[2]) diff=diff+step;
      exp=$signed(ps);
      if(code[3]) exp=exp-diff; else exp=exp+diff;
      inPCM=code; inValid=1;
      got=0;
      for(t=0;t<8 && !got;t=t+1) begin
        @(negedge clock);
        inValid=0;
        if(outValid === 1'b1) got=1;
      end
      if(!got) fail("no outValid after load+decode");
      d=$signed(outSamp)-exp;
      if(d<-1 || d>1) begin
        $display("ps=%0d si=%0d code=%0d exp=%0d got=%0d",$signed(ps),si,code,exp,$signed(outSamp));
        fail("output mismatch, loaded state wrong");
      end
      repeat(2) @(negedge clock);
    end
  endtask

  initial begin
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    run(16'sd1000, 7'd20, 4'd2, 0);    // positive
    run(-16'sd1000, 7'd30, 4'd1, 0);   // negative
    run(16'sd0, 7'd10, 4'd5, 0);       // zero
    run(16'sd0, 7'd0, 4'd0, 0);
    run(16'sd20000, 7'd40, 4'd3, 0);
    run(-16'sd20000, 7'd50, 4'd9, 0);
    run(16'sd12345, 7'd77, 4'd4, 0);
    run(-16'sd12345, 7'd1, 4'd14, 0);
    run(16'sd5000, 7'd60, 4'd12, 1);   // load priority over valid
    run(-16'sd300, 7'd5, 4'd6, 1);
    run(16'sd0, 7'd25, 4'd8, 1);
    run(16'sd2, 7'd88, 4'd0, 1);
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

// ===== Requirement Group: REQ_DEQUANTIZATION =====
module tb_REQ_DEQUANTIZATION;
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

  integer stab [0:88];
  initial begin
    stab[0]=7;stab[1]=8;stab[2]=9;stab[3]=10;stab[4]=11;stab[5]=12;stab[6]=13;stab[7]=14;
    stab[8]=16;stab[9]=17;stab[10]=19;stab[11]=21;stab[12]=23;stab[13]=25;stab[14]=28;stab[15]=31;
    stab[16]=34;stab[17]=37;stab[18]=41;stab[19]=45;stab[20]=50;stab[21]=55;stab[22]=60;stab[23]=66;
    stab[24]=73;stab[25]=80;stab[26]=88;stab[27]=97;stab[28]=107;stab[29]=118;stab[30]=130;stab[31]=143;
    stab[32]=157;stab[33]=173;stab[34]=190;stab[35]=209;stab[36]=230;stab[37]=253;stab[38]=279;stab[39]=307;
    stab[40]=337;stab[41]=371;stab[42]=408;stab[43]=449;stab[44]=494;stab[45]=544;stab[46]=598;stab[47]=658;
    stab[48]=724;stab[49]=796;stab[50]=876;stab[51]=963;stab[52]=1060;stab[53]=1166;stab[54]=1282;stab[55]=1411;
    stab[56]=1552;stab[57]=1707;stab[58]=1878;stab[59]=2066;stab[60]=2272;stab[61]=2499;stab[62]=2749;stab[63]=3024;
    stab[64]=3327;stab[65]=3660;stab[66]=4026;stab[67]=4428;stab[68]=4871;stab[69]=5358;stab[70]=5894;stab[71]=6484;
    stab[72]=7132;stab[73]=7845;stab[74]=8630;stab[75]=9493;stab[76]=10442;stab[77]=11487;stab[78]=12635;stab[79]=13899;
    stab[80]=15289;stab[81]=16818;stab[82]=18500;stab[83]=20350;stab[84]=22385;stab[85]=24623;stab[86]=27086;stab[87]=29794;stab[88]=32767;
  end

  function integer fdiv8(input integer a);
    begin
      if (a >= 0) fdiv8 = a/8;
      else fdiv8 = -((-a+7)/8);
    end
  endfunction

  task idle(input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) @(posedge clock);
      #1;
    end
  endtask

  task run(input [3:0] c, input integer idx, input integer p0);
    integer st, num, e8, lo, hi, got, n;
    reg [15:0] p16;
    reg [6:0] i7;
    begin
      st = stab[idx];
      num = st * (2*(c & 4'h7) + 1);
      e8 = c[3] ? (p0*8 - num) : (p0*8 + num);
      lo = fdiv8(e8);
      hi = (e8 - lo*8 == 0) ? lo : lo + 1;
      p16 = p0; i7 = idx;
      // reset for a clean state
      @(posedge clock); #1;
      reset=1; inValid=0; inStateLoad=0;
      idle(2);
      reset=0;
      idle(3);
      // load state
      inStateLoad=1; inPredictSamp=p16; inStepIndex=i7;
      idle(1);
      inStateLoad=0;
      idle(4);
      n=0;
      while(!inReady && n<20) begin idle(1); n=n+1; end
      if(!inReady) begin if (!__req_done) $fatal(1,"FAIL: [REQ_DEQUANTIZATION] inReady never high code=%0d idx=%0d",c,idx); end
      inPCM=c; inValid=1;
      @(posedge clock); #1;
      inValid=0; inPCM=0;
      n=0;
      while(!outValid && n<20) begin @(posedge clock); #1; n=n+1; end
      if(!outValid) begin if (!__req_done) $fatal(1,"FAIL: [REQ_DEQUANTIZATION] no outValid code=%0d idx=%0d",c,idx); end
      got = $signed(outSamp);
      if(got < lo || got > hi)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_DEQUANTIZATION] code=%0d idx=%0d p0=%0d got=%0d exp=[%0d,%0d]",c,idx,p0,got,lo,hi); end
      idle(3);
    end
  endtask

  integer m, s, k, q;
  integer idxs [0:5];
  integer preds [0:1];
  reg [3:0] code;
  initial begin
    idxs[0]=0; idxs[1]=8; idxs[2]=20; idxs[3]=40; idxs[4]=56; idxs[5]=60;
    preds[0]=1000; preds[1]=-1000;
    repeat(3) @(posedge clock);
    #1;
    for(q=0;q<2;q=q+1)
      for(k=0;k<6;k=k+1)
        for(m=0;m<8;m=m+1)
          for(s=0;s<2;s=s+1) begin
            code = {s[0], m[2:0]};
            run(code, idxs[k], preds[q]);
          end
    $display("PASS: [REQ_DEQUANTIZATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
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

  integer deqv [0:15];
  integer outv [0:15];
  integer nonzero_seen;

  task load(input [15:0] p, input [6:0] s);
    begin
      @(negedge clock);
      inPredictSamp=p; inStepIndex=s; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(6) @(negedge clock); // let stepSize/predictor settle
    end
  endtask

  // apply one code; check prePredSamp = predictor +/- dequantSamp
  task apply(input [3:0] c, output integer deq, output integer o);
    reg [19:0] pre_exp, p20, d20;
    integer k;
    reg got;
    begin
      @(negedge clock);
      inPCM=c; inValid=1;
      #2;
      p20 = {dut.predictorSamp[18], dut.predictorSamp};
      d20 = {1'b0, dut.dequantSamp};
      if (c[3]) pre_exp = p20 - d20; else pre_exp = p20 + d20;
      if (dut.prePredSamp !== pre_exp)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] code %h prePredSamp %h exp %h (pred %h deq %h)",
               c, dut.prePredSamp, pre_exp, p20, d20); end
      deq = dut.dequantSamp;
      @(negedge clock);
      inValid=0;
      got=0; k=0;
      while(!got && k<8) begin
        if(outValid) got=1; else begin @(negedge clock); k=k+1; end
      end
      if(!got) begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] no outValid for code %h", c); end
      o = $signed(outSamp);
      repeat(2) @(negedge clock);
    end
  endtask

  // For each magnitude, add and subtract from same loaded state
  task run_state(input [15:0] p, input [6:0] s, input integer check_sym);
    integer m, da, ds, oa, os, pv, diff;
    begin
      pv = $signed(p);
      for (m=0; m<8; m=m+1) begin
        load(p, s);
        apply(m[3:0], da, oa);
        load(p, s);
        apply({1'b1, m[2:0]}, ds, os);
        if (da !== ds)
          begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] dequant differs for sign, mag %0d: %0d vs %0d", m, da, ds); end
        if (da != 0) nonzero_seen = nonzero_seen + 1;
        if (check_sym) begin
          // add result above predictor, subtract result below (not saturated)
          diff = (oa - pv) - (pv - os);
          if (diff < -1 || diff > 1)
            begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] asymmetric outputs mag %0d add %0d sub %0d pred %0d", m, oa, os, pv); end
          if (oa < pv || os > pv)
            begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] wrong direction mag %0d add %0d sub %0d pred %0d", m, oa, os, pv); end
          if (m >= 4 && !(oa > pv && os < pv))
            begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] no movement mag %0d add %0d sub %0d", m, oa, os); end
        end
      end
    end
  endtask

  integer i, d, o;
  initial begin
    nonzero_seen = 0;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);

    run_state(16'sd1000, 7'd20, 1);
    run_state(16'sd0,    7'd40, 1);
    run_state(16'hF000,  7'd30, 1);   // negative predictor
    run_state(16'sd5000, 7'd10, 1);
    run_state(16'hE000,  7'd50, 1);
    // extreme predictors (saturation region): check internal sum only
    run_state(16'h7F00,  7'd60, 0);
    run_state(16'h8100,  7'd60, 0);

    // continuous sequence: prediction correction on running state
    load(16'sd0, 7'd10);
    for (i=0;i<40;i=i+1) apply(((i*5)+3)&15, d, o);

    if (nonzero_seen == 0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] dequantized difference always zero"); end
    $display("PASS: [REQ_PREDICTION_CORRECTION]");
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

// ===== Requirement Group: REQ_OUTPUT_GENERATION =====
module tb_REQ_OUTPUT_GENERATION;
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

  integer steptab [0:88];
  initial begin
    steptab[0]=7; steptab[1]=8; steptab[2]=9; steptab[3]=10; steptab[4]=11; steptab[5]=12;
    steptab[6]=13; steptab[7]=14; steptab[8]=16; steptab[9]=17; steptab[10]=19; steptab[11]=21;
    steptab[12]=23; steptab[13]=25; steptab[14]=28; steptab[15]=31; steptab[16]=34; steptab[17]=37;
    steptab[18]=41; steptab[19]=45; steptab[20]=50; steptab[21]=55; steptab[22]=60; steptab[23]=66;
    steptab[24]=73; steptab[25]=80; steptab[26]=88; steptab[27]=97; steptab[28]=107; steptab[29]=118;
    steptab[30]=130; steptab[31]=143; steptab[32]=157; steptab[33]=173; steptab[34]=190; steptab[35]=209;
    steptab[36]=230; steptab[37]=253; steptab[38]=279; steptab[39]=307; steptab[40]=337; steptab[41]=371;
    steptab[42]=408; steptab[43]=449; steptab[44]=494; steptab[45]=544; steptab[46]=598; steptab[47]=658;
    steptab[48]=724; steptab[49]=796; steptab[50]=876; steptab[51]=963; steptab[52]=1060; steptab[53]=1166;
    steptab[54]=1282; steptab[55]=1411; steptab[56]=1552; steptab[57]=1707; steptab[58]=1878; steptab[59]=2066;
    steptab[60]=2272; steptab[61]=2499; steptab[62]=2749; steptab[63]=3024; steptab[64]=3327; steptab[65]=3660;
    steptab[66]=4026; steptab[67]=4428; steptab[68]=4871; steptab[69]=5358; steptab[70]=5894; steptab[71]=6484;
    steptab[72]=7132; steptab[73]=7845; steptab[74]=8630; steptab[75]=9493; steptab[76]=10442; steptab[77]=11487;
    steptab[78]=12635; steptab[79]=13899; steptab[80]=15289; steptab[81]=16818; steptab[82]=18500; steptab[83]=20350;
    steptab[84]=22385; steptab[85]=24623; steptab[86]=27086; steptab[87]=29794; steptab[88]=32767;
  end

  function integer expect_first(input integer p, input integer idx, input [3:0] c);
    integer st, d, r;
    begin
      st = steptab[idx];
      d = st >> 3;
      if (c[2]) d = d + st;
      if (c[1]) d = d + (st >> 1);
      if (c[0]) d = d + (st >> 2);
      if (c[3]) r = p - d; else r = p + d;
      if (r > 32767) r = 32767;
      if (r < -32768) r = -32768;
      expect_first = r;
    end
  endfunction

  task run(input integer p, input integer idx, input [3:0] c, input integer tol);
    integer k, cnt, got, exp, diff, w;
    reg [15:0] cap;
    begin
      @(negedge clock);
      inPredictSamp = p[15:0]; inStepIndex = idx[6:0]; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      repeat (6) @(negedge clock);
      w = 0;
      while (!inReady && w < 50) begin @(negedge clock); w = w + 1; end
      if (!inReady) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] inReady never asserted"); end
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      cnt = 0; cap = 16'h0;
      for (k = 0; k < 10; k = k + 1) begin
        if (outValid === 1'b1) begin
          if (cnt == 0) cap = outSamp;
          cnt = cnt + 1;
        end else if (outValid !== 1'b0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid unknown"); end
        @(negedge clock);
      end
      if (cnt != 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid pulses=%0d (pred %0d idx %0d code %0h)", cnt, p, idx, c); end
      if (^cap === 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outSamp unknown"); end
      got = $signed(cap);
      exp = expect_first(p, idx, c);
      diff = got - exp;
      if (diff < 0) diff = -diff;
      if (diff > tol)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] pred %0d idx %0d code %0h got %0d exp %0d", p, idx, c, got, exp); end
    end
  endtask

  integer i;
  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    // normal outputs, both signs, all codes
    for (i = 0; i < 16; i = i + 1) run(1000, 10, i[3:0], 2);
    for (i = 0; i < 16; i = i + 1) run(-1000, 20, i[3:0], 2);
    run(0, 0, 4'h0, 2);
    run(0, 0, 4'h8, 2);
    run(-1, 5, 4'h2, 2);
    run(12345, 30, 4'h5, 2);
    run(-12345, 30, 4'hD, 2);
    // positive overflow at moderate step indices: saturate to 32767
    run(32767, 40, 4'h7, 0);
    run(32767, 40, 4'h4, 0);
    run(32767, 60, 4'h7, 0);
    run(30000, 60, 4'h7, 0);
    run(32000, 70, 4'h6, 0);
    run(32760, 20, 4'h5, 0);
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

// ===== Requirement Group: REQ_STEP_SIZE_LOOKUP =====
module tb_REQ_STEP_SIZE_LOOKUP;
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

  integer tbl [0:88];
  initial begin
    tbl[0]=7; tbl[1]=8; tbl[2]=9; tbl[3]=10; tbl[4]=11; tbl[5]=12; tbl[6]=13; tbl[7]=14;
    tbl[8]=16; tbl[9]=17; tbl[10]=19; tbl[11]=21; tbl[12]=23; tbl[13]=25; tbl[14]=28; tbl[15]=31;
    tbl[16]=34; tbl[17]=37; tbl[18]=41; tbl[19]=45; tbl[20]=50; tbl[21]=55; tbl[22]=60; tbl[23]=66;
    tbl[24]=73; tbl[25]=80; tbl[26]=88; tbl[27]=97; tbl[28]=107; tbl[29]=118; tbl[30]=130; tbl[31]=143;
    tbl[32]=157; tbl[33]=173; tbl[34]=190; tbl[35]=209; tbl[36]=230; tbl[37]=253; tbl[38]=279; tbl[39]=307;
    tbl[40]=337; tbl[41]=371; tbl[42]=408; tbl[43]=449; tbl[44]=494; tbl[45]=544; tbl[46]=598; tbl[47]=658;
    tbl[48]=724; tbl[49]=796; tbl[50]=876; tbl[51]=963; tbl[52]=1060; tbl[53]=1166; tbl[54]=1282; tbl[55]=1411;
    tbl[56]=1552; tbl[57]=1707; tbl[58]=1878; tbl[59]=2066; tbl[60]=2272; tbl[61]=2499; tbl[62]=2749; tbl[63]=3024;
    tbl[64]=3327; tbl[65]=3660; tbl[66]=4026; tbl[67]=4428; tbl[68]=4871; tbl[69]=5358; tbl[70]=5894; tbl[71]=6484;
    tbl[72]=7132; tbl[73]=7845; tbl[74]=8630; tbl[75]=9493; tbl[76]=10442; tbl[77]=11487; tbl[78]=12635; tbl[79]=13899;
    tbl[80]=15289; tbl[81]=16818; tbl[82]=18500; tbl[83]=20350; tbl[84]=22385; tbl[85]=24623; tbl[86]=27086; tbl[87]=29794;
    tbl[88]=32767;
  end

  // Candidate dequantization models (positive codes, predictor 0, clamped)
  function integer model(input integer c, input integer s, input integer m);
    integer d;
    begin
      if (c == 0)
        d = (s>>3) + ((m&4) ? s : 0) + ((m&2) ? (s>>1) : 0) + ((m&1) ? (s>>2) : 0);
      else if (c == 1)
        d = ((2*m+1)*s) >> 3;
      else
        d = ((2*m+1)*s + 4) >> 3;
      if (d > 32767) d = 32767;
      model = d;
    end
  endfunction

  integer mask = 7;   // surviving candidate models

  task apply_check(input integer idx, input integer code);
    integer step, c, k, e;
    reg got;
    reg [15:0] val;
    begin
      step = (idx > 88) ? 32767 : tbl[idx];
      // reset to known state
      @(negedge clock); reset = 1;
      repeat (2) @(negedge clock);
      reset = 0;
      @(negedge clock);
      inStateLoad = 1; inPredictSamp = 16'd0; inStepIndex = idx[6:0]; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      repeat (4) @(negedge clock);
      k = 0;
      while (!inReady && k < 20) begin @(negedge clock); k = k + 1; end
      if (!inReady) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] inReady never asserted idx %0d", idx); end
      inPCM = code[3:0]; inValid = 1;
      got = 0;
      for (k = 0; k < 10 && !got; k = k + 1) begin
        @(posedge clock); #1;
        if (outValid) begin
          got = 1;
          val = outSamp;
        end
        if (k == 0) begin @(negedge clock); inValid = 0; end
      end
      inValid = 0;
      if (!got) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] no outValid for idx %0d", idx); end
      for (c = 0; c < 3; c = c + 1) begin
        e = model(c, step, code & 7);
        if (val !== e[15:0]) mask = mask & ~(1 << c);
      end
      if (mask == 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] idx %0d code %0d step %0d got %0d matches no dequant model",
               idx, code, step, val); end
      repeat (2) @(negedge clock);
    end
  endtask

  integer i;
  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    // zero, max, intermediate, out-of-range
    for (i = 0; i < 128; i = i + 1) begin
      apply_check(i, 0);
      apply_check(i, 1);
      apply_check(i, 3);
    end
    apply_check(0, 7);
    apply_check(88, 7);
    apply_check(89, 7);
    apply_check(127, 7);
    apply_check(40, 7);
    $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_DEQUANTIZATION u_REQ_DEQUANTIZATION();
    tb_REQ_PREDICTION_CORRECTION u_REQ_PREDICTION_CORRECTION();
    tb_REQ_INPUT_READY u_REQ_INPUT_READY();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();
    tb_REQ_STEP_SIZE_LOOKUP u_REQ_STEP_SIZE_LOOKUP();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_DEQUANTIZATION.__req_done && u_REQ_PREDICTION_CORRECTION.__req_done && u_REQ_INPUT_READY.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_OUTPUT_INVALID.__req_done && u_REQ_STEP_SIZE_LOOKUP.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
