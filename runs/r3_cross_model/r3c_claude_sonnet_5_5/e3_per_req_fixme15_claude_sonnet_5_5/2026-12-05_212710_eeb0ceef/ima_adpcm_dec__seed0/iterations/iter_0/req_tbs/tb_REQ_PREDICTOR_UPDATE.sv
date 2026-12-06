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
  integer idxd [0:7];
  integer pred, idx;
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
    idxd[0]=-1;idxd[1]=-1;idxd[2]=-1;idxd[3]=-1;idxd[4]=2;idxd[5]=4;idxd[6]=6;idxd[7]=8;
  end

  task automatic load(input integer p, input integer i);
    begin
      @(negedge clock);
      inStateLoad=1; inValid=0; inPredictSamp=p[15:0]; inStepIndex=i[6:0];
      @(negedge clock);
      inStateLoad=0;
      pred=p; idx=i;
    end
  endtask

  task automatic send(input [3:0] c);
    integer step, d, n, got;
    reg [15:0] e;
    begin
      step=tbl[idx];
      d=step>>3;
      if(c[2]) d=d+step;
      if(c[1]) d=d+(step>>1);
      if(c[0]) d=d+(step>>2);
      if(c[3]) pred=pred-d; else pred=pred+d;
      if(pred>32767) pred=32767;
      if(pred<-32768) pred=-32768;
      idx=idx+idxd[c[2:0]];
      if(idx<0) idx=0;
      if(idx>88) idx=88;
      e=pred[15:0];
      @(negedge clock);
      inPCM=c; inValid=1;
      @(negedge clock);
      inValid=0;
      got=0;
      for(n=0;n<6 && !got;n=n+1) begin
        if(outValid) got=1; else @(negedge clock);
      end
      if(!got) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted");
      if(outSamp!==e) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outSamp mismatch code=%0d exp=%0d got=%0d",c,$signed(e),$signed(outSamp));
      @(negedge clock);
      @(negedge clock);
    end
  endtask

  integer k;
  initial begin
    repeat(3) @(negedge clock);
    reset=0;
    // normal
    load(0,0);
    for(k=0;k<16;k=k+1) send(k[3:0]);
    load(1000,20);
    for(k=0;k<16;k=k+1) send(k[3:0]);
    // positive overflow
    load(32000,60);
    send(4'h7); send(4'h7); send(4'h3);
    load(32767,88);
    send(4'h7);
    // negative overflow
    load(-32000,60);
    send(4'hF); send(4'hF); send(4'hB);
    load(-32768,88);
    send(4'hF);
    // near-boundary normal after saturation
    load(32767,10);
    send(4'h8); send(4'h0);
    load(-32768,10);
    send(4'h0); send(4'h8);
    // pseudo-random
    load(123,40);
    for(k=0;k<100;k=k+1) send($urandom);
    $display("PASS: [REQ_PREDICTOR_UPDATE]");
    $finish;
  end
endmodule
