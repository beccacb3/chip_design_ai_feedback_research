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
      if (outValid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not 0 in reset"); end
      if (outSamp !== 16'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not 0 in reset"); end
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
      if (!got) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] no outValid after decode"); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] decode sequence after reset differs from zero-state reference"); end
    end
  endtask

  task idle_check;
    begin
      repeat (3) begin
        @(negedge clock); #1;
        if (outValid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted idle after reset"); end
        if (outSamp !== 16'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp nonzero after reset"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] dirty state indistinguishable from reset state"); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outputs not cleared with reset+load"); end
      @(negedge clock);
      reset = 0; inStateLoad = 0;
      inPredictSamp = 0; inStepIndex = 0;
      @(negedge clock);
      idle_check();
      check_fresh("r3");
    end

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

  function integer expv(input [15:0] p, input integer idx, input [3:0] c);
    integer step, dq, s, m;
    begin
      step=tbl[idx]; m=c[2:0];
      dq=((2*m+1)*step)>>3;
      s=$signed(p);
      if (c[3]) s=s-dq; else s=s+dq;
      if (s>32767) s=32767;
      if (s<-32768) s=-32768;
      expv=s;
    end
  endfunction

  task run(input [15:0] p, input integer idx, input [3:0] c, input withvalid);
    integer e, g, n, d;
    begin
      @(negedge clock);
      reset=0; inPredictSamp=p; inStepIndex=idx[6:0]; inStateLoad=1;
      inValid=withvalid; inPCM=c;
      @(negedge clock);
      inStateLoad=0; inValid=0; inPredictSamp=16'h5555; inStepIndex=7'd40;
      repeat(4) @(negedge clock);
      inPCM=c; inValid=1;
      n=0;
      @(negedge clock);
      inValid=0;
      while (!outValid && n<10) begin @(negedge clock); n=n+1; end
      if (!outValid) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATE_LOAD] no outValid"); end
      e=expv(p,idx,c); g=$signed(outSamp);
      d=g-e; if (d<0) d=-d;
      if (d>1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATE_LOAD] p=%0d idx=%0d c=%0d got %0d exp %0d",$signed(p),idx,c,g,e); end
      repeat(3) @(negedge clock);
    end
  endtask

  initial begin
    repeat(3) @(negedge clock);
    reset=0;
    run(16'sd1000,10,4'd3,0);
    run(16'sd1000,10,4'd11,0);
    run(-16'sd1000,20,4'd5,0);
    run(-16'sd1000,20,4'd13,0);
    run(16'd0,0,4'd7,0);
    run(16'd0,0,4'd15,0);
    run(16'd0,88,4'd6,0);
    run(16'sd5000,50,4'd2,1);
    run(-16'sd5000,30,4'd9,1);
    run(16'd0,60,4'd4,1);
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
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid not low during idle"); end
        if (outSamp !== held)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outSamp changed during idle"); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid high with no valid input"); end
    end

    $display("PASS: [REQ_PREDICTOR_INVALID]");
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

  integer i, k;
  reg sawLow;

  task tick; begin @(posedge clock); #1; end endtask

  task chk_known; begin
    if (inReady !== 1'b0 && inReady !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady unknown"); end
  end endtask

  task send(input [3:0] c); begin
    inPCM = c; inValid = 1;
    sawLow = 0;
    for (k = 0; k < 5; k = k + 1) begin
      tick;
      chk_known;
      if (inReady === 1'b0) sawLow = 1;
      if (k == 0) inValid = 0;
    end
    if (!sawLow)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never deasserted after input"); end
    inValid = 0;
    for (k = 0; k < 3; k = k + 1) tick;
    if (inReady !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not 1 after idle following input"); end
  end endtask

  initial begin
    tick; tick; tick;
    reset = 0;
    tick; tick;
    chk_known;
    if (inReady !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after reset with no predictor"); end
    // state load
    inPredictSamp = 16'h0100; inStepIndex = 7'd10; inStateLoad = 1;
    tick;
    inStateLoad = 0;
    tick; tick;
    if (inReady !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after state load idle"); end
    // idle stability
    for (i = 0; i < 6; i = i + 1) begin
      tick;
      if (inReady !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] ready dropped while idle"); end
    end
    // several inputs
    for (i = 0; i < 16; i = i + 1) send(i[3:0]);
    // reset returns ready
    reset = 1; tick; tick; reset = 0; tick; tick;
    if (inReady !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] not ready after second reset"); end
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

  integer i;

  task idle_check(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clock);
        inValid = 0;
        inStateLoad = 0;
        inPCM = $random;
        inPredictSamp = $random;
        inStepIndex = $random;
        @(posedge clock);
        #1;
        if (outValid !== 1'b0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 while idle (no predictor valid)"); end
      end
    end
  endtask

  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    // settle after reset
    @(negedge clock);
    inValid = 0; inStateLoad = 0;
    @(posedge clock); #1;
    if (outValid !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 after reset"); end
    idle_check(20);

    // load state, let it settle
    @(negedge clock);
    inPredictSamp = 16'h1234; inStepIndex = 7'd20; inStateLoad = 1;
    @(negedge clock);
    inStateLoad = 0;
    repeat (4) @(negedge clock);
    idle_check(20);

    // one decode, then idle
    @(negedge clock);
    inPCM = 4'h5; inValid = 1;
    @(negedge clock);
    inValid = 0;
    repeat (4) @(negedge clock);
    idle_check(30);

    // reset during operation
    @(negedge clock);
    inPCM = 4'h3; inValid = 1;
    @(negedge clock);
    inValid = 0; reset = 1;
    @(posedge clock); #1;
    @(negedge clock);
    reset = 0;
    @(posedge clock); #1;
    if (outValid !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid not 0 after mid-operation reset"); end
    repeat (3) @(negedge clock);
    idle_check(20);

    $display("PASS: [REQ_OUTPUT_INVALID]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STEP_SIZE_LOOKUP =====
module tb_REQ_STEP_SIZE_LOOKUP;
    reg __req_done = 1'b0;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;
  integer i, k;
  integer tbl [0:88];

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock = ~clock;

  task init_tbl;
    integer t [0:88];
    begin
      t[0]=7;t[1]=8;t[2]=9;t[3]=10;t[4]=11;t[5]=12;t[6]=13;t[7]=14;t[8]=16;t[9]=17;
      t[10]=19;t[11]=21;t[12]=23;t[13]=25;t[14]=28;t[15]=31;t[16]=34;t[17]=37;t[18]=41;t[19]=45;
      t[20]=50;t[21]=55;t[22]=60;t[23]=66;t[24]=73;t[25]=80;t[26]=88;t[27]=97;t[28]=107;t[29]=118;
      t[30]=130;t[31]=143;t[32]=157;t[33]=173;t[34]=190;t[35]=209;t[36]=230;t[37]=253;t[38]=279;t[39]=307;
      t[40]=337;t[41]=371;t[42]=408;t[43]=449;t[44]=494;t[45]=544;t[46]=598;t[47]=658;t[48]=724;t[49]=796;
      t[50]=876;t[51]=963;t[52]=1060;t[53]=1166;t[54]=1282;t[55]=1411;t[56]=1552;t[57]=1707;t[58]=1878;t[59]=2066;
      t[60]=2272;t[61]=2499;t[62]=2749;t[63]=3024;t[64]=3327;t[65]=3660;t[66]=4026;t[67]=4428;t[68]=4871;t[69]=5358;
      t[70]=5894;t[71]=6484;t[72]=7132;t[73]=7845;t[74]=8630;t[75]=9493;t[76]=10442;t[77]=11487;t[78]=12635;t[79]=13899;
      t[80]=15289;t[81]=16818;t[82]=18500;t[83]=20350;t[84]=22385;t[85]=24623;t[86]=27086;t[87]=29794;t[88]=32767;
      for (k=0;k<89;k=k+1) tbl[k]=t[k];
    end
  endtask

  // Load state (pred=-32768, idx), decode one code, return diff from -32768
  task decode(input integer idx, input [3:0] pcm, output integer diff);
    integer n;
    reg done;
    reg signed [15:0] s;
    begin
      @(negedge clock);
      inStateLoad=1; inPredictSamp=16'h8000; inStepIndex=idx[6:0]; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
      inPCM=pcm; inValid=1;
      @(negedge clock);
      inValid=0;
      done=0; n=0; diff=0;
      while(!done && n<10) begin
        if (outValid) begin
          done=1;
          s = outSamp;
          diff = s + 32768;
        end else begin
          @(negedge clock); n=n+1;
        end
      end
      if (!done) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] no outValid idx %0d",idx); end
      repeat(2) @(negedge clock);
    end
  endtask

  // diff(pcm=2) - diff(pcm=0) should equal step>>1 (+-1 rounding tolerance)
  task check_idx(input integer idx);
    integer step, d0, d2, delta, expd, err;
    begin
      step = (idx>88) ? 32767 : tbl[idx];
      decode(idx, 4'd0, d0);
      decode(idx, 4'd2, d2);
      delta = d2 - d0;
      expd = step >> 1;
      err = delta - expd;
      if (err < -1 || err > 1)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] idx %0d step %0d exp delta %0d got %0d",idx,step,expd,delta); end
      // base diff (code 0) must be about step>>3
      if (d0 < (step>>3) - 1 || d0 > (step>>3) + 1)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] idx %0d base diff %0d vs step>>3 %0d",idx,d0,step>>3); end
    end
  endtask

  initial begin
    init_tbl;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);
    for (i=0;i<=88;i=i+1) check_idx(i);
    for (i=89;i<=127;i=i+1) check_idx(i);
    check_idx(0);
    check_idx(88);
    check_idx(127);
    $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_INPUT_READY u_REQ_INPUT_READY();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();
    tb_REQ_STEP_SIZE_LOOKUP u_REQ_STEP_SIZE_LOOKUP();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_INPUT_READY.__req_done && u_REQ_OUTPUT_INVALID.__req_done && u_REQ_STEP_SIZE_LOOKUP.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
