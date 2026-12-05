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
        $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] tb error: not positive overflow case");
      if (exact_sat==2 && (lo!=-32768 || hi!=-32768))
        $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] tb error: not negative overflow case");
      inPCM=c; inValid=1;
      @(negedge clock);
      inValid=0;
      got=0;
      for(n=0;n<6 && !got;n=n+1) begin
        if(outValid) got=1; else @(negedge clock);
      end
      if(!got) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted");
      o = $signed(outSamp);
      if (o<lo || o>hi)
        $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outSamp mismatch pred=%0d idx=%0d code=%0d exp=[%0d..%0d] got=%0d",p,i,c,lo,hi,o);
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
    $finish;
  end
endmodule
