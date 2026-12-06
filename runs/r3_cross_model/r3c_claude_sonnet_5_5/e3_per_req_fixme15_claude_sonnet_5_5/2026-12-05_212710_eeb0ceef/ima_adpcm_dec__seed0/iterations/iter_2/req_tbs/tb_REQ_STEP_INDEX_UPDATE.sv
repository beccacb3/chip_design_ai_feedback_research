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

  integer tbl [0:88];
  integer idxd [0:7];
  integer pred, idx;
  integer i, k, tmo, nchk;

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

  task load(input integer p, input integer s);
  begin
    @(negedge clock);
    inStateLoad=1; inValid=0;
    inPredictSamp=p[15:0]; inStepIndex=s[6:0];
    @(negedge clock);
    inStateLoad=0;
    pred=p; idx=s;
    repeat(6) @(negedge clock);
  end
  endtask

  // Send one code, capture output, compare against model (resync predictor to DUT)
  task send(input [3:0] c);
    integer st, d, m, e, got, diff, lim;
  begin
    tmo=0;
    while(inReady!==1'b1 && tmo<100) begin @(negedge clock); tmo=tmo+1; end
    if(inReady!==1'b1) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] inReady stuck low");
    inPCM=c; inValid=1;
    @(negedge clock);
    inValid=0;
    tmo=0;
    while(outValid!==1'b1 && tmo<30) begin @(negedge clock); tmo=tmo+1; end
    if(outValid!==1'b1) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] no outValid after inValid");
    got=$signed(outSamp);
    st=tbl[idx];
    m=c[2:0];
    d=st>>3;
    if(m[2]) d=d+st;
    if(m[1]) d=d+(st>>1);
    if(m[0]) d=d+(st>>2);
    if(c[3]) e=pred-d; else e=pred+d;
    lim=2;
    if(e>32767) e=32767;
    if(e<-32768) e=-32768;
    diff=got-e;
    if(diff<-lim || diff>lim)
      $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] idx %0d code %0d pred %0d got %0d exp %0d",idx,c,pred,got,e);
    nchk=nchk+1;
    pred=got;
    idx=idx+idxd[m];
    if(idx<0) idx=0;
    if(idx>88) idx=88;
    repeat(6) @(negedge clock);
  end
  endtask

  // Probe current step by sending a positive code 3 (small index change) from a known pred
  initial begin
    nchk=0;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(3) @(negedge clock);

    // underflow: index 0, decreasing codes, then verify step stays at table[0]
    load(0,0);
    for(i=0;i<6;i=i+1) send(i[0]?4'h8:4'h0);
    send(4'h3); send(4'h0); send(4'hB); send(4'h2);
    // grow, then shrink back below zero
    send(4'h7); send(4'h7);
    for(i=0;i<10;i=i+1) send(i[0]?4'h8:4'h0);
    load(0,1);
    for(i=0;i<4;i=i+1) send(4'h8);
    send(4'h6); send(4'h2); send(4'h1);
    load(0,2);
    for(i=0;i<5;i=i+1) send(4'h1);
    send(4'h2);

    // overflow: index 88 with growth codes
    load(0,88);
    for(i=0;i<6;i=i+1) send(i[0]?4'hF:4'h7);
    send(4'h3); send(4'hB); send(4'h5); send(4'hC);
    load(0,87);
    send(4'h7); send(4'hF); send(4'h6); send(4'h2);
    load(0,84);
    for(i=0;i<8;i=i+1) send(i[0]?4'hF:4'h7);
    load(0,86);
    for(i=0;i<6;i=i+1) send(4'h6);
    send(4'h0); send(4'h0); send(4'h3); send(4'h0);
    load(0,82);
    for(i=0;i<5;i=i+1) send(4'h5);
    send(4'h0);

    // normal
    for(k=0;k<8;k=k+1) begin
      load(100*k, 10*k+3);
      send(k[3:0]); send(4'h5); send(4'h2); send(4'hA); send(4'h4); send(4'h0);
    end
    load(0,40);
    for(i=0;i<60;i=i+1) send($urandom);
    load(0,0);
    for(i=0;i<40;i=i+1) send($urandom);
    load(0,88);
    for(i=0;i<40;i=i+1) send($urandom);

    if(nchk<100) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] too few checks %0d",nchk);
    $display("PASS: [REQ_STEP_INDEX_UPDATE]");
    $finish;
  end
endmodule
