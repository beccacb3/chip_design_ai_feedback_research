module tb_REQ_OUTPUT_GENERATION;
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
  integer k, r, p0, i0;

  initial begin
    tbl[0]=7;tbl[1]=8;tbl[2]=9;tbl[3]=10;tbl[4]=11;tbl[5]=12;tbl[6]=13;tbl[7]=14;
    tbl[8]=16;tbl[9]=17;tbl[10]=19;tbl[11]=21;tbl[12]=23;tbl[13]=25;tbl[14]=28;tbl[15]=31;
    tbl[16]=34;tbl[17]=37;tbl[18]=41;tbl[19]=45;tbl[20]=50;tbl[21]=55;tbl[22]=60;tbl[23]=66;
    tbl[24]=73;tbl[25]=80;tbl[26]=88;tbl[27]=97;tbl[28]=107;tbl[29]=118;tbl[30]=130;tbl[31]=143;
    tbl[32]=157;tbl[33]=173;tbl[34]=190;tbl[35]=209;tbl[36]=230;tbl[37]=253;tbl[38]=279;tbl[39]=307;
    tbl[40]=337;tbl[41]=371;tbl[42]=408;tbl[43]=449;tbl[44]=494;tbl[45]=544;tbl[46]=598;tbl[47]=658;
    tbl[48]=724;tbl[49]=796;tbl[50]=876;tbl[51]=963;tbl[52]=1060;tbl[53]=1166;tbl[54]=1282;tbl[55]=1411;
    tbl[56]=1552;tbl[57]=1707;tbl[58]=1878;tbl[59]=2066;tbl[60]=2272;tbl[61]=2499;tbl[62]=2749;tbl[63]=3024;
    tbl[64]=3327;tbl[65]=3660;tbl[66]=4026;tbl[67]=4428;tbl[68]=4871;tbl[69]=5358;tbl[70]=5894;tbl[71]=6484;
    tbl[72]=7132;tbl[73]=7845;tbl[74]=8630;tbl[75]=9493;tbl[76]=10442;tbl[77]=11487;tbl[78]=12635;tbl[79]=13899;
    tbl[80]=15289;tbl[81]=16818;tbl[82]=18500;tbl[83]=20350;tbl[84]=22385;tbl[85]=24623;tbl[86]=27086;tbl[87]=29794;tbl[88]=32767;
  end

  // load state, then decode one code and check output
  task one(input integer p, input integer i, input [3:0] c);
    integer st, d, n, w, pred;
    reg [15:0] exp;
    reg [15:0] pv;
    reg [6:0] iv;
    reg ok;
    begin
      pv = p; iv = i;
      @(negedge clock);
      inPredictSamp=pv; inStepIndex=iv; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(4) @(negedge clock);
      st=tbl[i];
      d=st>>3;
      if(c[2]) d=d+st;
      if(c[1]) d=d+(st>>1);
      if(c[0]) d=d+(st>>2);
      pred=p;
      if(c[3]) pred=pred-d; else pred=pred+d;
      if(pred>32767) pred=32767;
      if(pred<-32768) pred=-32768;
      exp=pred[15:0];
      w=0;
      while(inReady!==1'b1 && w<50) begin @(negedge clock); w=w+1; end
      if(inReady!==1'b1) $fatal(1,"FAIL: [REQ_OUTPUT_GENERATION] inReady never asserted");
      inPCM=c; inValid=1;
      @(negedge clock);
      inValid=0;
      ok=0; n=0;
      while(!ok && n<20) begin
        if(outValid===1'b1) ok=1; else begin @(negedge clock); n=n+1; end
      end
      if(!ok) $fatal(1,"FAIL: [REQ_OUTPUT_GENERATION] outValid never asserted");
      if(outSamp!==exp)
        $fatal(1,"FAIL: [REQ_OUTPUT_GENERATION] p=%0d i=%0d c=%0d outSamp=%0d expected=%0d",
               p,i,c,$signed(outSamp),$signed(exp));
      n=0;
      while(outValid===1'b1 && n<20) begin @(negedge clock); n=n+1; end
      repeat(2) @(negedge clock);
    end
  endtask

  initial begin
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);
    // positive overflow (modest, within 17-bit pre-output)
    one(32700,30,4'd7);
    one(32767,0,4'd6);
    one(32767,20,4'd4);
    one(32760,10,4'd1);
    one(30000,50,4'd7);
    // negative saturation
    one(-32700,30,4'd15);
    one(-32768,0,4'd9);
    // boundary: exactly max / min
    one(32767,0,4'd0);
    one(-32768,0,4'd8);
    // normal
    one(0,0,4'd0);
    one(1000,30,4'd0);
    for(k=0;k<16;k=k+1) one(1000,30,k[3:0]);
    for(k=0;k<16;k=k+1) one(-2000,20,k[3:0]);
    one(0,88,4'd3);
    one(0,88,4'd11);
    // random normal
    for(r=0;r<30;r=r+1) begin
      p0 = ($unsigned($random)%32001) - 16000;
      i0 = $unsigned($random)%41;
      one(p0,i0,$random);
    end
    $display("PASS: [REQ_OUTPUT_GENERATION]");
    $finish;
  end
endmodule
