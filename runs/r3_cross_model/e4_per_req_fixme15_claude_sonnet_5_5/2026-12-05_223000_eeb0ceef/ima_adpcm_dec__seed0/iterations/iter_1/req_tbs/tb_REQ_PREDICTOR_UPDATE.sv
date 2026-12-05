module tb_REQ_PREDICTOR_UPDATE;
  reg clock=0, reset=1;
  reg [3:0] inPCM=0; reg inValid=0;
  reg [15:0] inPredictSamp=0; reg [6:0] inStepIndex=0; reg inStateLoad=0;
  wire inReady, outValid; wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock = ~clock;

  integer steptab [0:88];
  integer idxtab [0:7];
  integer pred [0:2];
  integer sidx;
  reg alive [0:2];
  reg [15:0] expq [0:12287];
  integer wr, rd, i, m;

  initial begin
    idxtab[0]=-1; idxtab[1]=-1; idxtab[2]=-1; idxtab[3]=-1;
    idxtab[4]=2; idxtab[5]=4; idxtab[6]=6; idxtab[7]=8;
    steptab[0]=7; steptab[1]=8; steptab[2]=9; steptab[3]=10; steptab[4]=11;
    steptab[5]=12; steptab[6]=13; steptab[7]=14; steptab[8]=16; steptab[9]=17;
    steptab[10]=19; steptab[11]=21; steptab[12]=23; steptab[13]=25; steptab[14]=28;
    steptab[15]=31; steptab[16]=34; steptab[17]=37; steptab[18]=41; steptab[19]=45;
    steptab[20]=50; steptab[21]=55; steptab[22]=60; steptab[23]=66; steptab[24]=73;
    steptab[25]=80; steptab[26]=88; steptab[27]=97; steptab[28]=107; steptab[29]=118;
    steptab[30]=130; steptab[31]=143; steptab[32]=157; steptab[33]=173; steptab[34]=190;
    steptab[35]=209; steptab[36]=230; steptab[37]=253; steptab[38]=279; steptab[39]=307;
    steptab[40]=337; steptab[41]=371; steptab[42]=408; steptab[43]=449; steptab[44]=494;
    steptab[45]=544; steptab[46]=598; steptab[47]=658; steptab[48]=724; steptab[49]=796;
    steptab[50]=876; steptab[51]=963; steptab[52]=1060; steptab[53]=1166; steptab[54]=1282;
    steptab[55]=1411; steptab[56]=1552; steptab[57]=1707; steptab[58]=1878; steptab[59]=2066;
    steptab[60]=2272; steptab[61]=2499; steptab[62]=2749; steptab[63]=3024; steptab[64]=3327;
    steptab[65]=3660; steptab[66]=4026; steptab[67]=4428; steptab[68]=4871; steptab[69]=5358;
    steptab[70]=5894; steptab[71]=6484; steptab[72]=7132; steptab[73]=7845; steptab[74]=8630;
    steptab[75]=9493; steptab[76]=10442; steptab[77]=11487; steptab[78]=12635; steptab[79]=13899;
    steptab[80]=15289; steptab[81]=16818; steptab[82]=18500; steptab[83]=20350; steptab[84]=22385;
    steptab[85]=24623; steptab[86]=27086; steptab[87]=29794; steptab[88]=32767;
    wr=0; rd=0;
    alive[0]=1; alive[1]=1; alive[2]=1;
  end

  // output checker (negedge: outputs settled); a model is dropped on mismatch
  reg [15:0] e;
  reg any;
  always @(negedge clock) begin
    if (!reset && outValid) begin
      if (rd >= wr) $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] unexpected outValid");
      any = 0;
      for (m = 0; m < 3; m = m + 1) begin
        e = expq[m*4096 + rd];
        if (alive[m] && (outSamp !== e)) alive[m] = 0;
        if (alive[m]) any = 1;
      end
      if (!any)
        $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outSamp %0d matches no reference model (sample %0d)", $signed(outSamp), rd);
      rd = rd + 1;
    end
  end

  task load(input integer p, input integer s);
    begin
      @(negedge clock);
      inPredictSamp = p[15:0]; inStepIndex = s[6:0]; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      pred[0] = p; pred[1] = p*8; pred[2] = p*8; sidx = s;
    end
  endtask

  task send(input [3:0] c);
    integer st, d, np, mg, mm, o;
    begin
      st = steptab[sidx];
      mg = c[2:0];
      for (mm = 0; mm < 3; mm = mm + 1) begin
        if (mm == 0) begin
          d = st >>> 3;
          if (c[0]) d = d + (st >>> 2);
          if (c[1]) d = d + (st >>> 1);
          if (c[2]) d = d + st;
          np = c[3] ? pred[0] - d : pred[0] + d;
          if (np > 32767) np = 32767;
          if (np < -32768) np = -32768;
          pred[0] = np;
          o = np;
        end else begin
          d = (2*mg + 1) * st;
          np = c[3] ? pred[mm] - d : pred[mm] + d;
          if (np > 262143) np = 262143;
          if (np < -262144) np = -262144;
          pred[mm] = np;
          if (mm == 1) o = np >>> 3;
          else o = (np + 4) >>> 3;
          if (o > 32767) o = 32767;
          if (o < -32768) o = -32768;
        end
        expq[mm*4096 + wr] = o[15:0];
      end
      wr = wr + 1;
      sidx = sidx + idxtab[mg];
      if (sidx < 0) sidx = 0;
      if (sidx > 88) sidx = 88;
      @(negedge clock);
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
    end
  endtask

  task finish_scn;
    begin
      repeat (8) @(negedge clock);
      if (rd != wr) $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] output count %0d expected %0d", rd, wr);
    end
  endtask

  reg [15:0] rp;
  integer rpi;

  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    @(negedge clock);
    // normal
    load(0, 20);
    send(4'h3); send(4'h5); send(4'hA); send(4'h0); send(4'h9);
    finish_scn;
    // positive overflow
    load(32767, 88);
    send(4'h7); send(4'h7); send(4'h2);
    load(30000, 60);
    send(4'h6); send(4'h7);
    finish_scn;
    // negative overflow
    load(-32768, 88);
    send(4'hF); send(4'hF); send(4'hA);
    load(-30000, 60);
    send(4'hE); send(4'hF);
    finish_scn;
    // random
    for (i = 0; i < 300; i = i + 1) begin
      if (i % 40 == 0) begin
        rp = $random;
        rpi = $signed(rp);
        load(rpi, {$random} % 89);
      end
      send($random);
    end
    finish_scn;
    $display("PASS: [REQ_PREDICTOR_UPDATE]");
    $finish;
  end
endmodule
