module tb_REQ_PREDICTION_CORRECTION;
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
  integer idxtab [0:7];
  integer mp, mi;

  task init_tab;
    integer i;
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
      for(i=0;i<89;i=i+1) steptab[i]=t[i];
      idxtab[0]=-1;idxtab[1]=-1;idxtab[2]=-1;idxtab[3]=-1;
      idxtab[4]=2;idxtab[5]=4;idxtab[6]=6;idxtab[7]=8;
    end
  endtask

  task step_model(input [3:0] c, output integer res);
    integer st, d;
    begin
      st=steptab[mi];
      d=st>>3;
      if(c[2]) d=d+st;
      if(c[1]) d=d+(st>>1);
      if(c[0]) d=d+(st>>2);
      if(c[3]) mp=mp-d; else mp=mp+d;
      if(mp>32767) mp=32767;
      if(mp<-32768) mp=-32768;
      mi=mi+idxtab[c[2:0]];
      if(mi<0) mi=0;
      if(mi>88) mi=88;
      res=mp;
    end
  endtask

  task load(input [15:0] p, input [6:0] s);
    begin
      @(negedge clock);
      inPredictSamp=p; inStepIndex=s; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      mp=$signed(p); mi=s;
    end
  endtask

  task send(input [3:0] c);
    integer exp, k;
    reg [15:0] e16;
    reg got;
    begin
      step_model(c, exp);
      e16=exp[15:0];
      k=0;
      while(!inReady && k<20) begin @(negedge clock); k=k+1; end
      if(!inReady) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] inReady never high");
      inPCM=c; inValid=1;
      @(negedge clock);
      inValid=0;
      got=0; k=0;
      while(!got && k<10) begin
        if(outValid) got=1; else begin @(negedge clock); k=k+1; end
      end
      if(!got) $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] no outValid");
      if(outSamp!==e16)
        $fatal(1,"FAIL: [REQ_PREDICTION_CORRECTION] code %h got %h exp %h",c,outSamp,e16);
      @(negedge clock);
    end
  endtask

  integer i;
  initial begin
    init_tab;
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    // add_difference (sign=0)
    for(i=0;i<8;i=i+1) begin load(16'sd1000,7'd20); send(i[3:0]); end
    // subtract_difference (sign=1)
    for(i=8;i<16;i=i+1) begin load(16'sd1000,7'd20); send(i[3:0]); end
    // negative predictor
    for(i=0;i<16;i=i+1) begin load(16'hF000,7'd30); send(i[3:0]); end
    // saturation
    load(16'h7F00,7'd60); send(4'h7);
    load(16'h8100,7'd60); send(4'hF);
    // sequence with changing steps
    load(16'sd0,7'd0);
    for(i=0;i<40;i=i+1) send(((i*5)+3)&15);
    $display("PASS: [REQ_PREDICTION_CORRECTION]");
    $finish;
  end
endmodule
