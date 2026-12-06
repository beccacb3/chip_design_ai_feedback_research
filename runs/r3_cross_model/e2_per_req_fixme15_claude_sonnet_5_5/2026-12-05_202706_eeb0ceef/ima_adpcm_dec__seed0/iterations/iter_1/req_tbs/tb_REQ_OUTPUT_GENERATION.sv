module tb_REQ_OUTPUT_GENERATION;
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

  integer steptab [0:88];
  initial begin
    steptab[0]=7; steptab[1]=8; steptab[2]=9; steptab[3]=10; steptab[4]=11; steptab[5]=12;
    steptab[6]=13; steptab[7]=14; steptab[8]=16; steptab[9]=17; steptab[10]=19; steptab[11]=21;
    steptab[12]=23; steptab[13]=25; steptab[14]=28; steptab[15]=31; steptab[16]=34; steptab[17]=37;
    steptab[18]=41; steptab[19]=45; steptab[20]=50; steptab[21]=55; steptab[22]=60; steptab[23]=66;
    steptab[24]=73; steptab[25]=80; steptab[26]=88; steptab[27]=97; steptab[28]=107; steptab[29]=118;
    steptab[30]=130; steptab[31]=143; steptab[32]=157; steptab[33]=173; steptab[34]=190; steptab[35]=209;
    steptab[36]=230; steptab[37]=253; steptab[38]=279; steptab[39]=307; steptab[40]=337; steptab[41]=371;
    steptab[42]=408; steptab[43]=449; steptab[44]=494; steptab[45]=544; steptab[46]=598; steptab[47]=658;
    steptab[48]=724; steptab[49]=796; steptab[50]=876; steptab[51]=963; steptab[52]=1060; steptab[53]=1166;
    steptab[54]=1282; steptab[55]=1411; steptab[56]=1552; steptab[57]=1707; steptab[58]=1878; steptab[59]=2066;
    steptab[60]=2272; steptab[61]=2499; steptab[62]=2749; steptab[63]=3024; steptab[64]=3327; steptab[65]=3660;
    steptab[66]=4026; steptab[67]=4428; steptab[68]=4871; steptab[69]=5358; steptab[70]=5894; steptab[71]=6484;
    steptab[72]=7132; steptab[73]=7845; steptab[74]=8630; steptab[75]=9493; steptab[76]=10442; steptab[77]=11487;
    steptab[78]=12635; steptab[79]=13899; steptab[80]=15289; steptab[81]=16818; steptab[82]=18500; steptab[83]=20350;
    steptab[84]=22385; steptab[85]=24623; steptab[86]=27086; steptab[87]=29794; steptab[88]=32767;
  end

  // Expected first output after load (saturated); tol covers rounding differences
  function integer expect_first(input integer p, input integer idx, input [3:0] c);
    integer st, d, r;
    begin
      st = steptab[idx];
      d = st >> 3;
      if (c[2]) d = d + st;
      if (c[1]) d = d + (st >> 1);
      if (c[0]) d = d + (st >> 2);
      if (c[3]) r = p - d; else r = p + d;
      if (r > 32767) r = 32767;
      if (r < -32768) r = -32768;
      expect_first = r;
    end
  endfunction

  task run(input integer p, input integer idx, input [3:0] c, input integer tol);
    integer k, cnt, got, exp, diff, w;
    reg [15:0] cap;
    begin
      // load state
      @(negedge clock);
      inPredictSamp = p[15:0]; inStepIndex = idx[6:0]; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      repeat (6) @(negedge clock);
      // wait ready
      w = 0;
      while (!inReady && w < 50) begin @(negedge clock); w = w + 1; end
      if (!inReady) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] inReady never asserted");
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      cnt = 0; cap = 16'h0;
      for (k = 0; k < 10; k = k + 1) begin
        if (outValid === 1'b1) begin
          if (cnt == 0) cap = outSamp;
          cnt = cnt + 1;
        end else if (outValid !== 1'b0)
          $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid unknown");
        @(negedge clock);
      end
      if (cnt != 1) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid pulses=%0d (pred %0d idx %0d code %0h)", cnt, p, idx, c);
      if (^cap === 1'bx) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outSamp unknown");
      got = $signed(cap);
      exp = expect_first(p, idx, c);
      diff = got - exp;
      if (diff < 0) diff = -diff;
      if (diff > tol)
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] pred %0d idx %0d code %0h got %0d exp %0d", p, idx, c, got, exp);
    end
  endtask

  integer i;
  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    // normal outputs (lower 16 bits, signed), both signs, various codes
    for (i = 0; i < 16; i = i + 1) run(1000, 10, i[3:0], 2);
    for (i = 0; i < 16; i = i + 1) run(-1000, 20, i[3:0], 2);
    run(0, 0, 4'h0, 2);
    run(0, 0, 4'h8, 2);
    run(-1, 5, 4'h2, 2);
    run(12345, 30, 4'h5, 2);
    run(-12345, 30, 4'hD, 2);
    // positive overflow: must saturate to exactly 32767
    run(32000, 88, 4'h7, 0);
    run(32000, 88, 4'h4, 0);
    run(32767, 88, 4'h6, 0);
    run(30000, 80, 4'h7, 0);
    run(32767, 60, 4'h7, 0);
    // negative overflow: -32768
    run(-32000, 88, 4'hF, 0);
    run(-32768, 88, 4'hC, 0);
    $display("PASS: [REQ_OUTPUT_GENERATION]");
    $finish;
  end
endmodule
