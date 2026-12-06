module tb_REQ_PREDICTOR_UPDATE;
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
  integer mpred, midx; // mpred in 1/8 LSB units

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
      for (i=0;i<89;i=i+1) steptab[i]=t[i];
      idxtab[0]=-1;idxtab[1]=-1;idxtab[2]=-1;idxtab[3]=-1;
      idxtab[4]=2;idxtab[5]=4;idxtab[6]=6;idxtab[7]=8;
    end
  endtask

  task load(input integer p, input integer s);
    reg [15:0] pv;
    reg [6:0] sv;
    begin
      pv = p; sv = s;
      @(negedge clock);
      inStateLoad=1; inValid=0; inPredictSamp=pv; inStepIndex=sv;
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
      mpred=p*8; midx=s;
    end
  endtask

  task dec(input [3:0] c, input string name);
    integer step, diff, n, o, mag;
    reg [15:0] exp;
    reg got;
    begin
      step=steptab[midx];
      mag=c[2:0];
      diff=step*(2*mag+1);
      if (c[3]) mpred=mpred-diff; else mpred=mpred+diff;
      if (mpred>262143) mpred=262143;
      if (mpred<-262144) mpred=-262144;
      o=(mpred+4)>>>3;
      if (o>32767) o=32767;
      if (o<-32768) o=-32768;
      midx=midx+idxtab[mag];
      if (midx<0) midx=0;
      if (midx>88) midx=88;
      exp=o;
      @(negedge clock);
      inPCM=c; inValid=1;
      @(negedge clock);
      inValid=0;
      got=0;
      for (n=0;n<8 && !got;n=n+1) begin
        #1;
        if (outValid) got=1; else @(posedge clock);
      end
      if (!got) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outValid never asserted (%0s)",name);
      if (outSamp!==exp)
        $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] %0s code %0d got %0d exp %0d",name,c,$signed(outSamp),$signed(exp));
      repeat(4) @(negedge clock);
      if (outValid) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outValid stuck high (%0s)",name);
    end
  endtask

  integer i, rp, rs;
  initial begin
    init_tab;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);

    // positive overflow (reload before each so saturation does not carry)
    load(32767,0);  dec(4'd7,"posovf1");
    load(30000,66); dec(4'd7,"posovf2");
    load(30000,66); dec(4'd6,"posovf3");
    load(32000,50); dec(4'd5,"posovf4");
    load(32767,10); dec(4'd0,"posovf5");
    load(32767,88); dec(4'd7,"posovf6");
    // negative overflow
    load(-32768,0);  dec(4'd15,"negovf1");
    load(-30000,66); dec(4'd15,"negovf2");
    load(-30000,66); dec(4'd14,"negovf3");
    load(-32000,50); dec(4'd13,"negovf4");
    load(-32768,88); dec(4'd15,"negovf5");
    // normal
    load(0,0); dec(4'd0,"n0"); dec(4'd4,"n1"); dec(4'd8,"n2"); dec(4'd12,"n3");
    load(1000,20); dec(4'd3,"n4"); dec(4'd9,"n5");
    load(-1000,50); dec(4'd10,"n6"); dec(4'd1,"n7");
    load(0,10); for (i=0;i<16;i=i+1) dec(i[3:0],"all_codes");
    for (i=0;i<60;i=i+1) begin
      if (i%6==0) begin
        rp=$random; rp=rp%20000; rs=$urandom%15;
        load(rp,rs);
      end
      dec($urandom%16,"rand");
    end
    $display("PASS: [REQ_PREDICTOR_UPDATE]");
    $finish;
  end
endmodule
