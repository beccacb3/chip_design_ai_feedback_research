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
  integer expq [0:4095];
  integer wr=0, rd=0;
  integer i, n;

  initial begin
    n=0;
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

  task model(input [3:0] c);
    integer st, d;
  begin
    st=tbl[idx];
    d=st>>3;
    if(c[0]) d=d+(st>>2);
    if(c[1]) d=d+(st>>1);
    if(c[2]) d=d+st;
    if(c[3]) pred=pred-d; else pred=pred+d;
    if(pred>32767) pred=32767;
    if(pred<-32768) pred=-32768;
    idx=idx+idxd[c[2:0]];
    if(idx<0) idx=0;
    if(idx>88) idx=88;
    expq[wr]=pred; wr=wr+1;
  end
  endtask

  always @(posedge clock) begin
    if(outValid===1'b1 && !reset) begin
      if(rd>=wr) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] unexpected outValid");
      if($signed(outSamp)!==expq[rd])
        $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] sample %0d got %0d exp %0d",rd,$signed(outSamp),expq[rd]);
      rd=rd+1;
    end
  end

  task load(input integer p, input integer s);
  begin
    @(negedge clock);
    inStateLoad=1; inValid=0;
    inPredictSamp=p[15:0]; inStepIndex=s[6:0];
    @(negedge clock);
    inStateLoad=0;
    pred=p; idx=s;
    @(negedge clock);
  end
  endtask

  task send(input [3:0] c);
  begin
    inPCM=c; inValid=1;
    model(c);
    @(negedge clock);
    inValid=0;
    repeat(3) @(negedge clock);
  end
  endtask

  initial begin
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    // underflow
    load(0,0);
    for(i=0;i<6;i=i+1) send(4'h0);
    send(4'h7); send(4'h0); send(4'h0); send(4'h0); send(4'h0);
    load(0,1);
    for(i=0;i<4;i=i+1) send(4'h8);
    // overflow
    load(0,88);
    for(i=0;i<6;i=i+1) send(i[0]?4'hF:4'h7);
    load(0,84);
    for(i=0;i<8;i=i+1) send(i[0]?4'hF:4'h7);
    load(0,86);
    for(i=0;i<6;i=i+1) send(4'h6);
    send(4'h0); send(4'h0);
    // normal
    for(i=0;i<8;i=i+1) begin
      load(100*i, 10*i+3);
      send(i[3:0]); send(4'h5); send(4'h2); send(4'hA);
    end
    load(0,40);
    for(i=0;i<60;i=i+1) send($urandom);
    repeat(5) @(negedge clock);
    if(rd!=wr) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] missing outputs %0d/%0d",rd,wr);
    $display("PASS: [REQ_STEP_INDEX_UPDATE]");
    $finish;
  end
endmodule
