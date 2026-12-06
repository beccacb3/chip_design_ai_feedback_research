module tb_REQ_STATE_LOAD;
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

  integer stepTab [0:88];
  initial begin
    stepTab[0]=7; stepTab[1]=8; stepTab[2]=9; stepTab[3]=10; stepTab[4]=11;
    stepTab[5]=12; stepTab[6]=13; stepTab[7]=14; stepTab[8]=16; stepTab[9]=17;
    stepTab[10]=19; stepTab[11]=21; stepTab[12]=23; stepTab[13]=25; stepTab[14]=28;
    stepTab[15]=31; stepTab[16]=34; stepTab[17]=37; stepTab[18]=41; stepTab[19]=45;
    stepTab[20]=50; stepTab[21]=55; stepTab[22]=60; stepTab[23]=66; stepTab[24]=73;
    stepTab[25]=80; stepTab[26]=88; stepTab[27]=97; stepTab[28]=107; stepTab[29]=118;
    stepTab[30]=130; stepTab[31]=143; stepTab[32]=157; stepTab[33]=173; stepTab[34]=190;
    stepTab[35]=209; stepTab[36]=230; stepTab[37]=253; stepTab[38]=279; stepTab[39]=307;
    stepTab[40]=337; stepTab[41]=371; stepTab[42]=408; stepTab[43]=449; stepTab[44]=494;
    stepTab[45]=544; stepTab[46]=598; stepTab[47]=658; stepTab[48]=724; stepTab[49]=796;
    stepTab[50]=876; stepTab[51]=963; stepTab[52]=1060; stepTab[53]=1166; stepTab[54]=1282;
    stepTab[55]=1411; stepTab[56]=1552; stepTab[57]=1707; stepTab[58]=1878; stepTab[59]=2066;
    stepTab[60]=2272; stepTab[61]=2499; stepTab[62]=2749; stepTab[63]=3024; stepTab[64]=3327;
    stepTab[65]=3660; stepTab[66]=4026; stepTab[67]=4428; stepTab[68]=4871; stepTab[69]=5358;
    stepTab[70]=5894; stepTab[71]=6484; stepTab[72]=7132; stepTab[73]=7845; stepTab[74]=8630;
    stepTab[75]=9493; stepTab[76]=10442; stepTab[77]=11487; stepTab[78]=12635; stepTab[79]=13899;
    stepTab[80]=15289; stepTab[81]=16818; stepTab[82]=18500; stepTab[83]=20350; stepTab[84]=22385;
    stepTab[85]=24623; stepTab[86]=27086; stepTab[87]=29794; stepTab[88]=32767;
  end

  // Expected output: predictor held at x8 scale (pred<<3), diff at x8 scale
  // d8 = step*(2*mag+1); output = (pred8 +/- d8) >>> 3, clamped to 16 bits.
  function integer expv(input integer pred, input integer idx, input [3:0] c);
    integer st, d8, mag, p8, r;
    begin
      st = stepTab[idx];
      mag = c[2:0];
      d8 = st * (2*mag + 1);
      p8 = pred * 8;
      r = c[3] ? (p8 - d8) : (p8 + d8);
      r = r >>> 3;
      if (r > 32767) r = 32767;
      if (r < -32768) r = -32768;
      expv = r;
    end
  endfunction

  task load(input [15:0] p, input [6:0] idx, input withValid);
    begin
      @(negedge clock);
      inPredictSamp = p; inStepIndex = idx; inStateLoad = 1; inValid = withValid;
      inPCM = 4'h0;
      @(negedge clock);
      inStateLoad = 0; inValid = 0;
    end
  endtask

  task decode_check(input integer pred, input integer idx, input [3:0] c);
    integer e, got, k, diff;
    reg seen;
    begin
      e = expv(pred, idx, c);
      seen = 0;
      @(negedge clock);
      inPCM = c; inValid = 1;
      for (k = 0; k < 8 && !seen; k = k + 1) begin
        @(posedge clock);
        #1;
        if (outValid) begin
          seen = 1;
          got = $signed(outSamp);
          diff = got - e;
          if (diff > 1 || diff < -1)
            $fatal(1, "FAIL: [REQ_STATE_LOAD] pred=%0d idx=%0d code=%0d exp=%0d got=%0d", pred, idx, c, e, got);
        end
        if (k == 0) begin
          @(negedge clock);
          inValid = 0;
        end
      end
      if (!seen)
        $fatal(1, "FAIL: [REQ_STATE_LOAD] no outValid after decode");
      inValid = 0;
      repeat (4) @(negedge clock);
    end
  endtask

  integer i, j, m;
  integer preds [0:7];
  integer idxs [0:4];
  reg signed [15:0] ps;
  reg [6:0] is;
  reg seen2;

  initial begin
    preds[0]=1000; preds[1]=-1000; preds[2]=0; preds[3]=12000;
    preds[4]=-12000; preds[5]=1; preds[6]=-1; preds[7]=30000;
    idxs[0]=0; idxs[1]=20; idxs[2]=40; idxs[3]=10; idxs[4]=60;
    repeat (3) @(posedge clock);
    @(negedge clock); reset = 0;
    repeat (2) @(negedge clock);

    for (i = 0; i < 8; i = i + 1)
      for (j = 0; j < 5; j = j + 1) begin
        ps = preds[i];
        is = idxs[j];
        for (m = 0; m < 3; m = m + 1) begin
          load(ps, is, 0);
          case (m)
            0: decode_check(preds[i], idxs[j], 4'h0);
            1: decode_check(preds[i], idxs[j], 4'h9);
            default: decode_check(preds[i], idxs[j], 4'h3);
          endcase
        end
      end

    // load priority over valid: input must not be decoded during load
    load(16'd500, 7'd30, 0);
    load(16'd2000, 7'd20, 1);
    seen2 = 0;
    repeat (6) begin
      @(posedge clock); #1;
      if (outValid) seen2 = 1;
    end
    if (seen2)
      $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid asserted when load had priority over inValid");
    decode_check(2000, 20, 4'h5);

    // reload after a decode replaces state
    load(16'd100, 7'd5, 0);
    decode_check(100, 5, 4'h7);
    load(-16'sd300, 7'd25, 0);
    decode_check(-300, 25, 4'hA);

    $display("PASS: [REQ_STATE_LOAD]");
    $finish;
  end
endmodule
