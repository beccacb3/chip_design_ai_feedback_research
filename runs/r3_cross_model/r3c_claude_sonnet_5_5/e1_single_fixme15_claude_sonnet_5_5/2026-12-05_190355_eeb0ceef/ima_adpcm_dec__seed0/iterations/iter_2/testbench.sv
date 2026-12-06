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
  integer i, k;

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
      if(idx>88) idx=88;
    end
  endtask

  task dec(input [3:0] c);
    integer st, d, t, got, n, o;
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
      t=c[2:0];
      if(t<4) idx=idx-1; else idx=idx+(t-3)*2;
      // DUT: negative (sign-bit) or >88 index clamps to 88
      if(idx<0) idx=88;
      if(idx>88) idx=88;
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
      if(outSamp!==e) $fatal(1,"FAIL: outSamp %0d exp %0d code %0d",$signed(outSamp),$signed(e),c);
      repeat(4) @(negedge clock);
      if(outValid===1'b1) $fatal(1,"FAIL: outValid stuck");
    end
  endtask

  initial begin
    init_tbl;
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    load(16'd0,7'd0);
    for(i=0;i<16;i=i+1) dec(i[3:0]);
    load(16'h7000,7'd60);
    for(i=0;i<6;i=i+1) dec(4'd7);
    load(16'h9000,7'd60);
    for(i=0;i<6;i=i+1) dec(4'd15);
    load(16'd100,7'd5);
    for(i=0;i<10;i=i+1) dec(4'd0);
    load(16'd0,7'd80);
    for(i=0;i<12;i=i+1) dec(4'd7);
    for(i=0;i<12;i=i+1) dec(4'd3);
    for(k=0;k<8;k=k+1) begin
      load($random,$urandom_range(0,88));
      for(i=0;i<40;i=i+1) dec($urandom);
    end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
