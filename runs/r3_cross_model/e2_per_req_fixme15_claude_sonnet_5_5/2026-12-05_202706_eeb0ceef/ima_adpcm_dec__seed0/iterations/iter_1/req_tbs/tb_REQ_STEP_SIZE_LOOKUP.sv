module tb_REQ_STEP_SIZE_LOOKUP;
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
  initial begin
    tbl[0]=7; tbl[1]=8; tbl[2]=9; tbl[3]=10; tbl[4]=11; tbl[5]=12; tbl[6]=13; tbl[7]=14;
    tbl[8]=16; tbl[9]=17; tbl[10]=19; tbl[11]=21; tbl[12]=23; tbl[13]=25; tbl[14]=28; tbl[15]=31;
    tbl[16]=34; tbl[17]=37; tbl[18]=41; tbl[19]=45; tbl[20]=50; tbl[21]=55; tbl[22]=60; tbl[23]=66;
    tbl[24]=73; tbl[25]=80; tbl[26]=88; tbl[27]=97; tbl[28]=107; tbl[29]=118; tbl[30]=130; tbl[31]=143;
    tbl[32]=157; tbl[33]=173; tbl[34]=190; tbl[35]=209; tbl[36]=230; tbl[37]=253; tbl[38]=279; tbl[39]=307;
    tbl[40]=337; tbl[41]=371; tbl[42]=408; tbl[43]=449; tbl[44]=494; tbl[45]=544; tbl[46]=598; tbl[47]=658;
    tbl[48]=724; tbl[49]=796; tbl[50]=876; tbl[51]=963; tbl[52]=1060; tbl[53]=1166; tbl[54]=1282; tbl[55]=1411;
    tbl[56]=1552; tbl[57]=1707; tbl[58]=1878; tbl[59]=2066; tbl[60]=2272; tbl[61]=2499; tbl[62]=2749; tbl[63]=3024;
    tbl[64]=3327; tbl[65]=3660; tbl[66]=4026; tbl[67]=4428; tbl[68]=4871; tbl[69]=5358; tbl[70]=5894; tbl[71]=6484;
    tbl[72]=7132; tbl[73]=7845; tbl[74]=8630; tbl[75]=9493; tbl[76]=10442; tbl[77]=11487; tbl[78]=12635; tbl[79]=13899;
    tbl[80]=15289; tbl[81]=16818; tbl[82]=18500; tbl[83]=20350; tbl[84]=22385; tbl[85]=24623; tbl[86]=27086; tbl[87]=29794;
    tbl[88]=32767;
  end

  // Candidate dequantization models (positive codes, predictor 0, clamped)
  function integer model(input integer c, input integer s, input integer m);
    integer d;
    begin
      if (c == 0)
        d = (s>>3) + ((m&4) ? s : 0) + ((m&2) ? (s>>1) : 0) + ((m&1) ? (s>>2) : 0);
      else if (c == 1)
        d = ((2*m+1)*s) >> 3;
      else
        d = ((2*m+1)*s + 4) >> 3;
      if (d > 32767) d = 32767;
      model = d;
    end
  endfunction

  integer mask = 7;   // surviving candidate models

  task apply_check(input integer idx, input integer code);
    integer step, c, k, e;
    reg got;
    reg [15:0] val;
    begin
      step = (idx > 88) ? 32767 : tbl[idx];
      // reset to known state
      @(negedge clock); reset = 1;
      repeat (2) @(negedge clock);
      reset = 0;
      @(negedge clock);
      inStateLoad = 1; inPredictSamp = 16'd0; inStepIndex = idx[6:0]; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      repeat (4) @(negedge clock);
      k = 0;
      while (!inReady && k < 20) begin @(negedge clock); k = k + 1; end
      if (!inReady) $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] inReady never asserted idx %0d", idx);
      inPCM = code[3:0]; inValid = 1;
      got = 0;
      for (k = 0; k < 10 && !got; k = k + 1) begin
        @(posedge clock); #1;
        if (outValid) begin
          got = 1;
          val = outSamp;
        end
        if (k == 0) begin @(negedge clock); inValid = 0; end
      end
      inValid = 0;
      if (!got) $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] no outValid for idx %0d", idx);
      for (c = 0; c < 3; c = c + 1) begin
        e = model(c, step, code & 7);
        if (val !== e[15:0]) mask = mask & ~(1 << c);
      end
      if (mask == 0)
        $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] idx %0d code %0d step %0d got %0d matches no dequant model",
               idx, code, step, val);
      repeat (2) @(negedge clock);
    end
  endtask

  integer i;
  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    // zero, max, intermediate, out-of-range
    for (i = 0; i < 128; i = i + 1) begin
      apply_check(i, 0);
      apply_check(i, 1);
      apply_check(i, 3);
    end
    apply_check(0, 7);
    apply_check(88, 7);
    apply_check(89, 7);
    apply_check(127, 7);
    apply_check(40, 7);
    $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
    $finish;
  end
endmodule
