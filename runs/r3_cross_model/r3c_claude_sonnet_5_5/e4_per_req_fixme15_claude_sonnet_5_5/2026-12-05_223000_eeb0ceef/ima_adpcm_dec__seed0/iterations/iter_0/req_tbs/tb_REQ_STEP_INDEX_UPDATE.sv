module tb_REQ_STEP_INDEX_UPDATE;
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
  integer idx, pred;
  integer i, k;
  reg [15:0] expq [0:4095];
  integer wr, rd;

  task init_tab;
    integer t [0:88];
    begin
      steptab[0]=7;steptab[1]=8;steptab[2]=9;steptab[3]=10;steptab[4]=11;steptab[5]=12;
      steptab[6]=13;steptab[7]=14;steptab[8]=16;steptab[9]=17;steptab[10]=19;steptab[11]=21;
      steptab[12]=23;steptab[13]=25;steptab[14]=28;steptab[15]=31;steptab[16]=34;steptab[17]=37;
      steptab[18]=41;steptab[19]=45;steptab[20]=50;steptab[21]=55;steptab[22]=60;steptab[23]=66;
      steptab[24]=73;steptab[25]=80;steptab[26]=88;steptab[27]=97;steptab[28]=107;steptab[29]=118;
      steptab[30]=130;steptab[31]=143;steptab[32]=157;steptab[33]=173;steptab[34]=190;steptab[35]=209;
      steptab[36]=230;steptab[37]=253;steptab[38]=279;steptab[39]=307;steptab[40]=337;steptab[41]=371;
      steptab[42]=408;steptab[43]=449;steptab[44]=494;steptab[45]=544;steptab[46]=598;steptab[47]=658;
      steptab[48]=724;steptab[49]=796;steptab[50]=876;steptab[51]=963;steptab[52]=1060;steptab[53]=1166;
      steptab[54]=1282;steptab[55]=1411;steptab[56]=1552;steptab[57]=1707;steptab[58]=1878;steptab[59]=2066;
      steptab[60]=2272;steptab[61]=2499;steptab[62]=2749;steptab[63]=3024;steptab[64]=3327;steptab[65]=3660;
      steptab[66]=4026;steptab[67]=4428;steptab[68]=4871;steptab[69]=5358;steptab[70]=5894;steptab[71]=6484;
      steptab[72]=7132;steptab[73]=7845;steptab[74]=8630;steptab[75]=9493;steptab[76]=10442;steptab[77]=11487;
      steptab[78]=12635;steptab[79]=13899;steptab[80]=15289;steptab[81]=16818;steptab[82]=18500;steptab[83]=20350;
      steptab[84]=22385;steptab[85]=24623;steptab[86]=27086;steptab[87]=29794;steptab[88]=32767;
    end
  endtask

  // output monitor
  always @(posedge clock) if (outValid && !reset) begin
    if (rd>=wr) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] unexpected outValid");
    if (outSamp !== expq[rd])
      $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] sample %0d got %0d exp %0d",rd,$signed(outSamp),$signed(expq[rd]));
    rd = rd+1;
  end

  task load(input integer sidx);
    begin
      @(negedge clock);
      inStateLoad=1; inPredictSamp=0; inStepIndex=sidx; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      idx=sidx; pred=0;
      repeat(3) @(negedge clock);
    end
  endtask

  task feed(input [3:0] c);
    integer st, d;
    begin
      st=steptab[idx];
      d=st>>3;
      if(c[0]) d=d+(st>>2);
      if(c[1]) d=d+(st>>1);
      if(c[2]) d=d+st;
      if(c[3]) pred=pred-d; else pred=pred+d;
      if(pred>32767) pred=32767;
      if(pred<-32768) pred=-32768;
      idx=idx+((c[2:0]<4)?-1:((c[2:0]-3)*2));
      if(idx<0) idx=0;
      if(idx>88) idx=88;
      expq[wr]=pred[15:0]; wr=wr+1;
      inPCM=c; inValid=1;
      @(negedge clock);
      while(!inReady) @(negedge clock);
      inValid=0;
      repeat(3) @(negedge clock);
    end
  endtask

  initial begin
    init_tab; wr=0; rd=0;
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    // underflow
    load(0);
    for(i=0;i<10;i=i+1) feed(4'h0);
    feed(4'h7); for(i=0;i<5;i=i+1) feed(4'h0);
    feed(4'h8); feed(4'h1); feed(4'h9);
    // overflow
    load(88);
    for(i=0;i<8;i=i+1) feed(4'h7);
    for(i=0;i<4;i=i+1) feed(4'hF);
    feed(4'h4); feed(4'h6);
    load(86);
    for(i=0;i<6;i=i+1) feed(4'h6);
    // normal: climb whole range
    load(0);
    for(i=0;i<50;i=i+1) feed(4'h7);
    for(i=0;i<50;i=i+1) feed(4'h0);
    // normal random
    load(40);
    k=12345;
    for(i=0;i<300;i=i+1) begin
      k=(k*1103515245+12345)&32'h7fffffff;
      feed(k[19:16]);
    end
    repeat(10) @(negedge clock);
    if(rd!==wr) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] missing outputs %0d/%0d",rd,wr);
    $display("PASS: [REQ_STEP_INDEX_UPDATE]");
    $finish;
  end
endmodule
