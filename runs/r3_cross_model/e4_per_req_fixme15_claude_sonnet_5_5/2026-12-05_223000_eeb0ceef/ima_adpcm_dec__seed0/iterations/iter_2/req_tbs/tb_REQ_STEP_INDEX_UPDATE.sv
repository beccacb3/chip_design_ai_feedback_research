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
  integer mp, mi;       // model predictor / index
  integer s, c, k, n, got, exp_s;
  reg [3:0] code_r;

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
      for(i=0;i<89;i=i+1) steptab[i]=t[i];
    end
  endtask

  // load state (predictor 0) and update model
  task load(input integer sidx);
    begin
      @(negedge clock);
      inStateLoad=1; inValid=0; inPredictSamp=16'd0; inStepIndex=sidx[6:0];
      @(negedge clock);
      inStateLoad=0;
      repeat(6) @(negedge clock);
      mp=0; mi=sidx;
    end
  endtask

  // send one code, compare outSamp to reference model, update model
  task do_code(input [3:0] code, input integer idx_dbg);
    integer step, diff, ni;
    begin
      step=steptab[mi];
      diff=step/8;
      if(code[2]) diff=diff+step;
      if(code[1]) diff=diff+step/2;
      if(code[0]) diff=diff+step/4;
      if(code[3]) mp=mp-diff; else mp=mp+diff;
      if(mp>32767) mp=32767;
      if(mp<-32768) mp=-32768;
      if(code[2:0]<4) ni=mi-1; else ni=mi+(code[2:0]-3)*2;
      if(ni<0) ni=0;
      if(ni>88) ni=88;
      mi=ni;
      n=0;
      while(!inReady && n<50) begin @(negedge clock); n=n+1; end
      if(!inReady) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] inReady never asserted");
      inPCM=code; inValid=1;
      @(negedge clock);
      inValid=0;
      n=0;
      while(!outValid && n<30) begin @(negedge clock); n=n+1; end
      if(!outValid) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] outValid never asserted");
      got=$signed(outSamp);
      if(got!==mp)
        $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] ctx %0d code %0d: got %0d expected %0d (model idx now %0d)",
               idx_dbg,code,got,mp,mi);
      repeat(4) @(negedge clock);
    end
  endtask

  initial begin
    init_tab;
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    // every start index x every code; probe with opposite-sign max code exposes new step
    for(s=0;s<=88;s=s+1) begin
      for(c=0;c<16;c=c+1) begin
        code_r=c[3:0];
        load(s);
        do_code(code_r,s);
        // probe: opposite sign to current predictor, magnitude 7 (step*15/8)
        if(mp>=0) do_code(4'hF,s); else do_code(4'h7,s);
        // second probe: tests index again
        if(mp>=0) do_code(4'hD,s); else do_code(4'h5,s);
      end
    end
    // sustained underflow at index 0
    load(0);
    for(k=0;k<12;k=k+1) do_code(4'h0,1000+k);
    do_code(4'h7,1100);
    do_code(4'h8,1101);
    do_code(4'hF,1102);
    // sustained overflow toward 88
    load(80);
    for(k=0;k<10;k=k+1) do_code((k%2)?4'hF:4'h7,2000+k);
    for(k=0;k<4;k=k+1) do_code(4'h0,2100+k);
    for(k=0;k<4;k=k+1) do_code(4'h8,2200+k);
    // climb from 0 to 88 then back down
    load(0);
    for(k=0;k<30;k=k+1) do_code((k%2)?4'hF:4'h7,3000+k);
    for(k=0;k<100;k=k+1) do_code((k%2)?4'h8:4'h0,3100+k);
    $display("PASS: [REQ_STEP_INDEX_UPDATE]");
    $finish;
  end
endmodule
