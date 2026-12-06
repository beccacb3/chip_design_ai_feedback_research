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

  // Output monitor: records first outValid sample after clear
  integer ocnt = 0;
  reg [15:0] ofirst = 0;
  always @(posedge clock) begin
    if (outValid === 1'b1) begin
      if (ocnt == 0) ofirst <= outSamp;
      ocnt <= ocnt + 1;
    end
  end

  reg [15:0] res;

  task decode(input [3:0] c);
    integer t;
    begin
      t = 0;
      while (inReady !== 1'b1 && t < 100) begin @(negedge clock); t = t + 1; end
      if (inReady !== 1'b1) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] inReady timeout");
      ocnt = 0;
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      t = 0;
      while (ocnt == 0 && t < 30) begin @(negedge clock); t = t + 1; end
      if (ocnt == 0) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid timeout code %0d", c);
      repeat (6) @(negedge clock);
      res = ofirst;
      if (^res === 1'bx) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outSamp X code %0d", c);
    end
  endtask

  task load(input integer p, input integer i);
    begin
      inPredictSamp = p[15:0]; inStepIndex = i[6:0]; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      repeat (6) @(negedge clock);
    end
  endtask

  // Apply code c from start index, then probe new step with code 4
  task check_delta(input [3:0] c, input integer start);
    integer exp_idx, d, diff, s, expdiff, a, b;
    reg [15:0] r1, r2;
    begin
      case (c[2:0])
        3'd0, 3'd1, 3'd2, 3'd3: d = -1;
        3'd4: d = 2;
        3'd5: d = 4;
        3'd6: d = 6;
        default: d = 8;
      endcase
      exp_idx = start + d;
      if (exp_idx < 0) exp_idx = 0;
      if (exp_idx > 88) exp_idx = 88;
      s = tbl[exp_idx];
      expdiff = (s >> 3) + s;
      load(0, start);
      decode(c);
      r1 = res;
      decode(4'd4);
      r2 = res;
      a = {{16{r1[15]}}, r1};
      b = {{16{r2[15]}}, r2};
      diff = b - a;
      if (diff != expdiff)
        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] code %0d start idx %0d: probe diff %0d exp %0d (new idx %0d, delta %0d)",
               c, start, diff, expdiff, exp_idx, d);
    end
  endtask

  integer c, k;
  integer starts [0:2];
  initial begin
    init_tbl;
    starts[0] = 30; starts[1] = 45; starts[2] = 0;
    repeat (3) @(negedge clock);
    reset = 0;
    repeat (4) @(negedge clock);
    for (k = 0; k < 3; k = k + 1) begin
      for (c = 0; c < 16; c = c + 1) begin
        check_delta(c[3:0], starts[k]);
      end
    end
    $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
    $finish;
  end
endmodule
