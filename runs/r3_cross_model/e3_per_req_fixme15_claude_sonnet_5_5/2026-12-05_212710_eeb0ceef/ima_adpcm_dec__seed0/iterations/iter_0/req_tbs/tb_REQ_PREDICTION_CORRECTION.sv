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
  integer pred, sidx;

  initial begin
    idxtab[0]=-1; idxtab[1]=-1; idxtab[2]=-1; idxtab[3]=-1;
    idxtab[4]=2; idxtab[5]=4; idxtab[6]=6; idxtab[7]=8;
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

  task load(input integer p, input integer s);
    begin
      @(negedge clock);
      inPredictSamp = p[15:0]; inStepIndex = s[6:0]; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      pred=p; sidx=s;
    end
  endtask

  task send(input [3:0] c);
    integer step, d, t, n;
    reg [15:0] exp;
    reg got;
    begin
      step = steptab[sidx];
      d = step>>3;
      if (c[0]) d = d + (step>>2);
      if (c[1]) d = d + (step>>1);
      if (c[2]) d = d + step;
      if (c[3]) t = pred - d; else t = pred + d;
      if (t > 32767) t = 32767;
      if (t < -32768) t = -32768;
      pred = t;
      sidx = sidx + idxtab[c[2:0]];
      if (sidx < 0) sidx = 0;
      if (sidx > 88) sidx = 88;
      exp = t[15:0];
      inPCM = c; inValid = 1;
      got = 0;
      for (n=0; n<8 && !got; n=n+1) begin
        @(posedge clock);
        #1;
        if (n==0) begin end
        if (outValid) begin
          got = 1;
          if (outSamp !== exp)
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] code %h exp %h got %h", c, exp, outSamp);
        end
        if (n==0) begin @(negedge clock); inValid = 0; end
      end
      if (!got) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] no outValid");
      inValid = 0;
      repeat (2) @(negedge clock);
    end
  endtask

  integer i, k;
  integer ps [0:5];
  integer ss [0:3];
  initial begin
    ps[0]=0; ps[1]=1000; ps[2]=-1000; ps[3]=30000; ps[4]=-30000; ps[5]=12345;
    ss[0]=0; ss[1]=20; ss[2]=60; ss[3]=88;
    repeat (3) @(negedge clock);
    reset=0;
    @(negedge clock);
    for (k=0;k<6;k=k+1)
      for (i=0;i<4;i=i+1)
        for (integer c=0;c<16;c=c+1) begin
          load(ps[k], ss[i]);
          send(c[3:0]);
        end
    // random sequences
    load(0, 30);
    for (i=0;i<200;i=i+1) send($random);
    load(32000, 80);
    for (i=0;i<20;i=i+1) send(4'h7);
    load(-32000, 80);
    for (i=0;i<20;i=i+1) send(4'hF);
    $display("PASS: [REQ_PREDICTION_CORRECTION]");
    $finish;
  end
endmodule
