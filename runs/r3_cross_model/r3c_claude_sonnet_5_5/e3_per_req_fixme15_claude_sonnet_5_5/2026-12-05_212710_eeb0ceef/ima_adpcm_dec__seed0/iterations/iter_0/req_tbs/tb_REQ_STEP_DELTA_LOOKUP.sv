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
  integer pred, idx;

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

  task model(input [3:0] c);
    integer st, d;
    begin
      st = tbl[idx];
      d = st>>3;
      if (c[0]) d = d + (st>>2);
      if (c[1]) d = d + (st>>1);
      if (c[2]) d = d + st;
      if (c[3]) pred = pred - d; else pred = pred + d;
      if (pred > 32767) pred = 32767;
      if (pred < -32768) pred = -32768;
      case (c[2:0])
        0,1,2,3: idx = idx - 1;
        4: idx = idx + 2;
        5: idx = idx + 4;
        6: idx = idx + 6;
        7: idx = idx + 8;
      endcase
      if (idx < 0) idx = 0;
      if (idx > 88) idx = 88;
    end
  endtask

  task decode(input [3:0] c);
    integer t;
    reg [15:0] e;
    begin
      t = 0;
      while (!inReady && t < 100) begin @(negedge clock); t = t + 1; end
      if (!inReady) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] inReady timeout");
      model(c);
      e = pred[15:0];
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      t = 0;
      while (!outValid && t < 50) begin @(negedge clock); t = t + 1; end
      if (!outValid) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid timeout code %0d", c);
      if (outSamp !== e)
        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] code %0d got %0d exp %0d", c, $signed(outSamp), $signed(e));
      @(negedge clock);
    end
  endtask

  task load(input integer p, input integer i);
    begin
      inPredictSamp = p[15:0]; inStepIndex = i[6:0]; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      @(negedge clock);
      pred = p; idx = i;
    end
  endtask

  integer c, k;
  initial begin
    init_tbl;
    repeat (3) @(negedge clock);
    reset = 0;
    repeat (2) @(negedge clock);
    for (c = 0; c < 16; c = c + 1) begin
      load(0, 40);
      decode(c[3:0]);
      decode(4'd4);
      decode(4'd0);
      decode(4'd1);
    end
    // lower clamp: repeated code 0 from index 2
    load(1000, 2);
    for (k = 0; k < 5; k = k + 1) decode(4'd0);
    decode(4'd4);
    // upper clamp
    load(0, 86);
    for (k = 0; k < 3; k = k + 1) decode(4'd7);
    decode(4'd3);
    // each code from index 20
    for (c = 0; c < 8; c = c + 1) begin
      load(100, 20);
      decode(c[3:0]);
      decode(4'd2);
      decode(4'd5);
    end
    $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
    $finish;
  end
endmodule
