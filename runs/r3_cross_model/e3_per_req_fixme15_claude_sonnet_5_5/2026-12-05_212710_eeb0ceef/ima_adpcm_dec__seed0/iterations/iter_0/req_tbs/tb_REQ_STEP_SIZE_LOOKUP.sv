module tb_REQ_STEP_SIZE_LOOKUP;
  reg clock=0, reset=1;
  reg [3:0] inPCM=0;
  reg inValid=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  reg inStateLoad=0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock=~clock;

  integer tbl [0:88];
  integer i;

  function integer stepof(input integer idx);
    if (idx<=88) stepof=tbl[idx]; else stepof=32767;
  endfunction

  task run(input integer idx, input [3:0] code);
    integer st, diff, exp, t;
    reg [15:0] e;
    begin
      st=stepof(idx);
      diff=(st>>3);
      if (code[2]) diff=diff+st;
      if (code[1]) diff=diff+(st>>1);
      if (code[0]) diff=diff+(st>>2);
      // standard: bit2->step, bit1->step>>1, bit0->step>>2
      if (code[3]) exp=-diff; else exp=diff;
      if (exp>32767) exp=32767;
      if (exp<-32768) exp=-32768;
      e=exp[15:0];
      @(negedge clock);
      inStateLoad=1; inPredictSamp=0; inStepIndex=idx[6:0];
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
      inPCM=code; inValid=1;
      @(negedge clock);
      inValid=0;
      t=0;
      while (!outValid && t<10) begin @(negedge clock); t=t+1; end
      if (!outValid) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] outValid timeout idx=%0d",idx);
      if (outSamp!==e)
        $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] idx=%0d code=%0d got %0d exp %0d",idx,code,$signed(outSamp),$signed(e));
      repeat(3) @(negedge clock);
    end
  endtask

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
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);
    for (i=0;i<=88;i=i+1) run(i,4'd7);
    run(89,4'd7); run(90,4'd7); run(100,4'd7); run(127,4'd7);
    run(0,4'd15); run(40,4'd5); run(60,4'd13); run(120,4'd3);
    $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
    $finish;
  end
endmodule
