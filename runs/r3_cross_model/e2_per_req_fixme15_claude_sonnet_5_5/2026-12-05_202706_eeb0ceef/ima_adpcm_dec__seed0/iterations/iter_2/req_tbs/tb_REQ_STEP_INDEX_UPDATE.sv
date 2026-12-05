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
  integer idxtab [0:7];
  integer prev, idx, first;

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

  task idle(input integer n);
    integer k;
  begin
    for (k=0;k<n;k=k+1) @(negedge clock);
  end
  endtask

  task load(input integer p, input integer s);
    reg [15:0] pv;
  begin
    pv = p[15:0];
    @(negedge clock);
    inValid=0; inStateLoad=1; inPredictSamp=pv; inStepIndex=s[6:0];
    @(negedge clock);
    inStateLoad=0;
    idle(6);
    prev=$signed(pv); idx=s; first=1;
  end
  endtask

  // send one code, capture output, check delta vs model (first sample after load unchecked)
  task send(input [3:0] c);
    integer st, d, e, got, k, dif, tmo;
    reg found;
  begin
    tmo=0;
    @(negedge clock);
    while (!inReady && tmo<50) begin @(negedge clock); tmo=tmo+1; end
    if (!inReady) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] inReady never asserted");
    inValid=1; inPCM=c;
    @(negedge clock);
    inValid=0;
    found=0; got=0;
    for (k=0;k<10 && !found;k=k+1) begin
      if (outValid) begin found=1; got=$signed(outSamp); end
      else @(negedge clock);
    end
    if (!found) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] no outValid after inValid idx=%0d code=%0d",idx,c);
    st=steptab[idx];
    d=(st*(2*c[2:0]+1))/8;
    if (c[3]) e=prev-d; else e=prev+d;
    if (e>32767) e=32767;
    if (e<-32768) e=-32768;
    dif=got-e;
    if (!first && (dif<-3 || dif>3))
      $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] sample mismatch idx=%0d code=%0d got %0d exp %0d",idx,c,got,e);
    first=0;
    prev=got;
    idx=idx+idxtab[c[2:0]];
    if (idx<0) idx=0;
    if (idx>88) idx=88;
    idle(3);
  end
  endtask

  integer i,j;
  initial begin
    init_tab; prev=0; idx=0; first=1;
    repeat(3) @(negedge clock);
    reset=0;
    idle(3);
    // underflow: index clamps at 0
    load(0,0);
    send(4'h0);
    for (i=0;i<6;i=i+1) send(4'h0);
    send(4'h7); send(4'h0); send(4'h0); send(4'h0); send(4'h0); send(4'h8);
    // underflow with sign
    load(0,1);
    send(4'h0);
    for (i=0;i<4;i=i+1) send(4'h8);
    send(4'h9); send(4'hF);
    // overflow: index clamps at 88
    load(0,88);
    send(4'h0);
    for (i=0;i<4;i=i+1) send(4'h7);
    send(4'h0); send(4'h4); send(4'hC); send(4'h0);
    // near overflow
    load(0,85);
    send(4'h0);
    for (i=0;i<4;i=i+1) send(4'h6);
    for (i=0;i<10;i=i+1) send(4'h0);
    load(0,87);
    send(4'h0);
    send(4'h4); send(4'h4); send(4'h0); send(4'h0);
    // normal, all codes, from several indices
    for (j=0;j<4;j=j+1) begin
      load(0,20+j*15);
      send(4'h0);
      for (i=0;i<16;i=i+1) send(i[3:0]);
    end
    // random
    for (j=0;j<6;j=j+1) begin
      load(0,(j==0)?0:(j==1)?1:(j==2)?87:(j==3)?88:(j*13));
      send(4'h0);
      for (i=0;i<50;i=i+1) send($urandom);
    end
    $display("PASS: [REQ_STEP_INDEX_UPDATE]");
    $finish;
  end
endmodule
