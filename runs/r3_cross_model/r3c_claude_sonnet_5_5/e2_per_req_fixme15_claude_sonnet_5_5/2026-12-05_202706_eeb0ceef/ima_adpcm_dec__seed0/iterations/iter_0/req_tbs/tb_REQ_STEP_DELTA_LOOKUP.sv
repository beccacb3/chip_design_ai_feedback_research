module tb_REQ_STEP_DELTA_LOOKUP;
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
  end

  function integer delta(input [2:0] c);
    case (c)
      4: delta=2; 5: delta=4; 6: delta=6; 7: delta=8;
      default: delta=-1;
    endcase
  endfunction

  task send(input [3:0] c);
    integer t;
    begin
      @(negedge clock);
      inPCM=c; inValid=1;
      t=0;
      // wait for acceptance
      @(posedge clock);
      while (!outValid && t<20) begin @(posedge clock); t=t+1; end
      #1;
      if (!outValid) $fatal(1,"FAIL: [REQ_STEP_DELTA_LOOKUP] no outValid");
      @(negedge clock);
      inValid=0;
    end
  endtask

  task loadst(input [6:0] idx);
    begin
      @(negedge clock);
      inPredictSamp=0; inStepIndex=idx; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      @(negedge clock);
    end
  endtask

  integer ids [0:4];
  integer k,c,s,i,ni,step,exp;
  reg [3:0] code;
  reg [15:0] first;
  initial begin
    ids[0]=40; ids[1]=10; ids[2]=20; ids[3]=60; ids[4]=30;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);
    for (k=0;k<5;k=k+1)
      for (c=0;c<8;c=c+1)
        for (s=0;s<2;s=s+1) begin
          i=ids[k];
          code={s[0],c[2:0]};
          loadst(i[6:0]);
          send(code);
          first=outSamp;
          ni=i+delta(c[2:0]);
          if (ni<0) ni=0;
          if (ni>88) ni=88;
          step=tbl[ni];
          // probe: code 0 from current predictor
          send(4'd0);
          exp=$signed(first)+(step>>3);
          if (exp>32767) exp=32767;
          if (exp<-32768) exp=-32768;
          if ($signed(outSamp)!==exp)
            $fatal(1,"FAIL: [REQ_STEP_DELTA_LOOKUP] code %0d idx %0d: got %0d exp %0d",code,i,$signed(outSamp),exp);
        end
    $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
    $finish;
  end
endmodule
