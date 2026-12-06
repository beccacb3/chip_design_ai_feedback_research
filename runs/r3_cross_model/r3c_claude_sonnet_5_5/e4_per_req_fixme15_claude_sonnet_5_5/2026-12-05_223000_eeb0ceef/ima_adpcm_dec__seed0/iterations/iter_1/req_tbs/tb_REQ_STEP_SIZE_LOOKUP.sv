module tb_REQ_STEP_SIZE_LOOKUP;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;
  integer i, k;
  integer tbl [0:88];

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock = ~clock;

  task init_tbl;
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
      for (k=0;k<89;k=k+1) tbl[k]=t[k];
    end
  endtask

  // Load state (pred=-32768, idx), decode one code, return diff from -32768
  task decode(input integer idx, input [3:0] pcm, output integer diff);
    integer n;
    reg done;
    reg signed [15:0] s;
    begin
      @(negedge clock);
      inStateLoad=1; inPredictSamp=16'h8000; inStepIndex=idx[6:0]; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
      inPCM=pcm; inValid=1;
      @(negedge clock);
      inValid=0;
      done=0; n=0; diff=0;
      while(!done && n<10) begin
        if (outValid) begin
          done=1;
          s = outSamp;
          diff = s + 32768;
        end else begin
          @(negedge clock); n=n+1;
        end
      end
      if (!done) $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] no outValid idx %0d",idx);
      repeat(2) @(negedge clock);
    end
  endtask

  // diff(pcm=2) - diff(pcm=0) should equal step>>1 (+-1 rounding tolerance)
  task check_idx(input integer idx);
    integer step, d0, d2, delta, expd, err;
    begin
      step = (idx>88) ? 32767 : tbl[idx];
      decode(idx, 4'd0, d0);
      decode(idx, 4'd2, d2);
      delta = d2 - d0;
      expd = step >> 1;
      err = delta - expd;
      if (err < -1 || err > 1)
        $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] idx %0d step %0d exp delta %0d got %0d",idx,step,expd,delta);
      // base diff (code 0) must be about step>>3
      if (d0 < (step>>3) - 1 || d0 > (step>>3) + 1)
        $fatal(1,"FAIL: [REQ_STEP_SIZE_LOOKUP] idx %0d base diff %0d vs step>>3 %0d",idx,d0,step>>3);
    end
  endtask

  initial begin
    init_tbl;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(2) @(negedge clock);
    for (i=0;i<=88;i=i+1) check_idx(i);
    for (i=89;i<=127;i=i+1) check_idx(i);
    check_idx(0);
    check_idx(88);
    check_idx(127);
    $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
    $finish;
  end
endmodule
