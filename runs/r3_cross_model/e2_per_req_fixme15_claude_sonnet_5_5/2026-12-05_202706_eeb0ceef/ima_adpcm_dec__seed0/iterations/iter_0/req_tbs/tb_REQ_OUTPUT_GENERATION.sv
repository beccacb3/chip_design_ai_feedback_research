module tb_REQ_OUTPUT_GENERATION;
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
  integer idxtab [0:15];
  integer mpred, midx;
  integer expq [0:4095];
  integer nexp, ngot;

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
    idxtab[0]=-1; idxtab[1]=-1; idxtab[2]=-1; idxtab[3]=-1; idxtab[4]=2; idxtab[5]=4; idxtab[6]=6; idxtab[7]=8;
    idxtab[8]=-1; idxtab[9]=-1; idxtab[10]=-1; idxtab[11]=-1; idxtab[12]=2; idxtab[13]=4; idxtab[14]=6; idxtab[15]=8;
  end

  task model(input [3:0] c);
    integer st, d;
    begin
      st = steptab[midx];
      d = st >> 3;
      if (c[2]) d = d + st;
      if (c[1]) d = d + (st >> 1);
      if (c[0]) d = d + (st >> 2);
      if (c[3]) mpred = mpred - d; else mpred = mpred + d;
      if (mpred > 32767) mpred = 32767;
      if (mpred < -32768) mpred = -32768;
      midx = midx + idxtab[c];
      if (midx < 0) midx = 0;
      if (midx > 88) midx = 88;
      expq[nexp] = mpred;
      nexp = nexp + 1;
    end
  endtask

  // collect outputs
  always @(posedge clock) begin
    if (!reset && outValid) begin
      if (ngot >= nexp) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] unexpected outValid");
      if ($signed(outSamp) !== expq[ngot])
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] sample %0d got %0d exp %0d", ngot, $signed(outSamp), expq[ngot]);
      ngot = ngot + 1;
    end
  end

  task load(input integer p, input integer i);
    begin
      @(negedge clock);
      inPredictSamp = p[15:0]; inStepIndex = i[6:0]; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      mpred = p; midx = i;
    end
  endtask

  task send(input [3:0] c);
    begin
      @(negedge clock);
      while (!inReady) @(negedge clock);
      inPCM = c; inValid = 1;
      model(c);
      @(negedge clock);
      inValid = 0;
    end
  endtask

  task drain;
    integer k;
    begin
      for (k = 0; k < 10; k = k + 1) @(negedge clock);
      if (ngot !== nexp) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output count %0d expected %0d", ngot, nexp);
    end
  endtask

  integer i;
  initial begin
    nexp = 0; ngot = 0; mpred = 0; midx = 0;
    repeat (3) @(negedge clock);
    reset = 0;
    // normal
    load(0, 20);
    for (i = 0; i < 40; i = i + 1) send($urandom);
    drain;
    // positive overflow
    load(32000, 88);
    for (i = 0; i < 6; i = i + 1) send(4'h7);
    drain;
    if (expq[nexp-1] !== 32767) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] model positive sat");
    // negative saturation
    load(-32000, 88);
    for (i = 0; i < 6; i = i + 1) send(4'hF);
    drain;
    // recover to normal
    load(100, 10);
    for (i = 0; i < 30; i = i + 1) send($urandom);
    drain;
    $display("PASS: [REQ_OUTPUT_GENERATION]");
    $finish;
  end
endmodule
