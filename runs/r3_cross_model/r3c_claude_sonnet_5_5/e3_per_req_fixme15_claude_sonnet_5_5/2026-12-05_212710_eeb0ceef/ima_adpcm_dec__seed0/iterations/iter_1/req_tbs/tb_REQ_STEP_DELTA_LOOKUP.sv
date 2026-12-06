module tb_REQ_STEP_DELTA_LOOKUP;
  reg clock = 0, reset = 1;
  reg [3:0] inPCM = 0;
  reg inValid = 0;
  reg [15:0] inPredictSamp = 0;
  reg [6:0] inStepIndex = 0;
  reg inStateLoad = 0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock), .reset(reset), .inPCM(inPCM), .inValid(inValid),
    .inReady(inReady), .inPredictSamp(inPredictSamp), .inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad), .outSamp(outSamp), .outValid(outValid));

  always #5 clock = ~clock;

  integer tbl [0:88];

  task init_tbl;
    integer i;
    integer v [0:88];
    begin
      v[0]=7;v[1]=8;v[2]=9;v[3]=10;v[4]=11;v[5]=12;v[6]=13;v[7]=14;v[8]=16;v[9]=17;
      v[10]=19;v[11]=21;v[12]=23;v[13]=25;v[14]=28;v[15]=31;v[16]=34;v[17]=37;v[18]=41;v[19]=45;
      v[20]=50;v[21]=55;v[22]=60;v[23]=66;v[24]=73;v[25]=80;v[26]=88;v[27]=97;v[28]=107;v[29]=118;
      v[30]=130;v[31]=143;v[32]=157;v[33]=173;v[34]=190;v[35]=209;v[36]=230;v[37]=253;v[38]=279;v[39]=307;
      v[40]=337;v[41]=371;v[42]=408;v[43]=449;v[44]=494;v[45]=544;v[46]=598;v[47]=658;v[48]=724;v[49]=796;
      v[50]=876;v[51]=963;v[52]=1060;v[53]=1166;v[54]=1282;v[55]=1411;v[56]=1552;v[57]=1707;v[58]=1878;v[59]=2066;
      v[60]=2272;v[61]=2499;v[62]=2749;v[63]=3024;v[64]=3327;v[65]=3660;v[66]=4026;v[67]=4428;v[68]=4871;v[69]=5358;
      v[70]=5894;v[71]=6484;v[72]=7132;v[73]=7845;v[74]=8630;v[75]=9493;v[76]=10442;v[77]=11487;v[78]=12635;v[79]=13899;
      v[80]=15289;v[81]=16818;v[82]=18500;v[83]=20350;v[84]=22385;v[85]=24623;v[86]=27086;v[87]=29794;v[88]=32767;
      for (i=0;i<89;i=i+1) tbl[i]=v[i];
    end
  endtask

  reg [15:0] res;

  // Send one code, capture the resulting outSamp
  task decode(input [3:0] c);
    integer t;
    begin
      t = 0;
      while (!inReady && t < 100) begin @(negedge clock); t = t + 1; end
      if (!inReady) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] inReady timeout");
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      t = 0;
      while (!outValid && t < 20) begin @(negedge clock); t = t + 1; end
      if (!outValid) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid timeout code %0d", c);
      res = outSamp;
      if (^res === 1'bx) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outSamp X code %0d", c);
      repeat (3) @(negedge clock);
    end
  endtask

  task load(input integer p, input integer i);
    begin
      inPredictSamp = p[15:0]; inStepIndex = i[6:0]; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      repeat (3) @(negedge clock);
    end
  endtask

  // Apply code c from start index, then probe the new step size using code 4
  task check_delta(input [3:0] c, input integer start);
    integer exp_idx, d, j, found, diff, s;
    reg [15:0] r1, r2;
    begin
      d = (c[2:0] <= 3) ? -1 : (2 * (c[2:0] - 3));
      exp_idx = start + d;
      load(0, start);
      decode(c);
      r1 = res;
      decode(4'd4);
      r2 = res;
      diff = $signed(r2) - $signed(r1);
      found = -1;
      for (j = 0; j < 89; j = j + 1) begin
        s = tbl[j];
        if (diff == (s >> 3) + s) found = j;
      end
      if (found < 0)
        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] code %0d probe diff %0d matches no step", c, diff);
      if (found != exp_idx)
        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] code %0d start idx %0d: new idx %0d exp %0d (delta %0d)",
               c, start, found, exp_idx, d);
    end
  endtask

  integer c, k;
  initial begin
    init_tbl;
    repeat (3) @(negedge clock);
    reset = 0;
    repeat (2) @(negedge clock);
    // All 8 low-bit codes, sign bit 0 and 1, from two start indices
    for (k = 0; k < 2; k = k + 1) begin
      for (c = 0; c < 16; c = c + 1) begin
        check_delta(c[3:0], (k == 0) ? 30 : 45);
      end
    end
    $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
    $finish;
  end
endmodule
