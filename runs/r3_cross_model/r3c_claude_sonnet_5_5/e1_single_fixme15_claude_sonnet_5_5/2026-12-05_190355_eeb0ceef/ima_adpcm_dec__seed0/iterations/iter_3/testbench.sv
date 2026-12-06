module tb;
  reg clock=0, reset=1;
  reg [3:0] inPCM=0;
  reg inValid=0, inStateLoad=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock=~clock;

  integer tbl [0:88];
  integer pred8, idx;   // predictor with 3 fractional bits
  integer i, k, seed;

  task init_tbl;
    begin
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
  endtask

  task load(input [15:0] p, input [6:0] s);
    integer sp;
    begin
      @(negedge clock);
      inPredictSamp=p; inStepIndex=s; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
      sp=$signed(p);
      pred8=sp*8; idx=s;
    end
  endtask

  // index delta for a code
  function integer idelta(input [3:0] c);
    integer t;
    begin
      t=c[2:0];
      if(t<4) idelta=-1; else idelta=(t-3)*2;
    end
  endfunction

  // pick random code keeping index within 1..80 (avoid ambiguous clamps)
  function [3:0] safe_code(input integer dummy);
    reg [3:0] c;
    integer tries, nx;
    begin
      c=$urandom;
      tries=0;
      nx=idx+idelta(c);
      while((nx<1 || nx>80) && tries<50) begin
        c=$urandom; nx=idx+idelta(c); tries=tries+1;
      end
      if(nx<1 || nx>80) c=(idx<40)? 4'd7 : 4'd0;
      safe_code=c;
    end
  endfunction

  task dec(input [3:0] c);
    integer st, d, got, n, o;
    reg [15:0] e;
    begin
      st=tbl[idx];
      d=st;
      if(c[2]) d=d+8*st;
      if(c[1]) d=d+4*st;
      if(c[0]) d=d+2*st;
      if(c[3]) pred8=pred8-d; else pred8=pred8+d;
      if(pred8>262143) pred8=262143;
      if(pred8<-262144) pred8=-262144;
      idx=idx+idelta(c);
      o=(pred8+4)>>>3;
      if(o>32767) o=32767;
      if(o<-32768) o=-32768;
      e=o;
      n=0;
      while(inReady!==1'b1 && n<50) begin @(negedge clock); n=n+1; end
      if(inReady!==1'b1) $fatal(1,"FAIL: inReady never high");
      inPCM=c; inValid=1;
      @(negedge clock);
      inValid=0;
      got=0; n=0;
      while(!got && n<20) begin
        if(outValid===1'b1) got=1; else begin @(negedge clock); n=n+1; end
      end
      if(!got) $fatal(1,"FAIL: no outValid");
      if(outSamp!==e) $fatal(1,"FAIL: outSamp %0d exp %0d code %0d idx_after %0d",$signed(outSamp),$signed(e),c,idx);
      repeat(4) @(negedge clock);
      if(outValid===1'b1) $fatal(1,"FAIL: outValid stuck");
    end
  endtask

  initial begin
    init_tbl;
    seed=1;
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    // every code from a mid-range index (each reload keeps index in range)
    for(i=0;i<16;i=i+1) begin
      load(16'd1000,7'd40);
      dec(i[3:0]);
      dec(4'd0);
      dec(4'd9);
    end
    // positive saturation
    load(16'h7000,7'd60);
    for(i=0;i<3;i=i+1) dec(4'd7);
    // negative saturation
    load(16'h9000,7'd60);
    for(i=0;i<3;i=i+1) dec(4'd15);
    // index decay (codes 0..3 reduce index)
    load(16'd100,7'd20);
    for(i=0;i<10;i=i+1) dec(4'd0);
    // index growth
    load(16'd0,7'd30);
    for(i=0;i<5;i=i+1) dec(4'd6);
    for(i=0;i<5;i=i+1) dec(4'd3);
    // reload mid-stream replaces state
    load(16'hFF00,7'd45);
    dec(4'd5); dec(4'd13);
    load(16'd5,7'd10);
    dec(4'd2);
    // random
    for(k=0;k<10;k=k+1) begin
      load($urandom,$urandom_range(10,70));
      for(i=0;i<30;i=i+1) dec(safe_code(0));
    end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
