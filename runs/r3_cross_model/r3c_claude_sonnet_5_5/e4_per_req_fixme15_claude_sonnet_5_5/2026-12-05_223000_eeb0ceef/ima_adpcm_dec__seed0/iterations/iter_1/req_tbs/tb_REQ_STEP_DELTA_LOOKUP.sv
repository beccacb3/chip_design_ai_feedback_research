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

  integer pred, idx;

  function integer dlt(input [2:0] c);
    case (c)
      3'd4: dlt = 2; 3'd5: dlt = 4; 3'd6: dlt = 6; 3'd7: dlt = 8;
      default: dlt = -1;
    endcase
  endfunction

  function integer model(input [3:0] c);
    integer st, d, p;
    begin
      st = stepTab[idx];
      d = st >> 3;
      if (c[2]) d = d + st;
      if (c[1]) d = d + (st >> 1);
      if (c[0]) d = d + (st >> 2);
      p = c[3] ? pred - d : pred + d;
      if (p > 32767) p = 32767;
      if (p < -32768) p = -32768;
      pred = p;
      idx = idx + dlt(c[2:0]);
      if (idx < 0) idx = 0;
      if (idx > 88) idx = 88;
      model = p;
    end
  endfunction

  task idle(input integer n);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) @(negedge clock);
    end
  endtask

  task send(input [3:0] c);
    integer t, e;
    reg [15:0] e16;
    reg got;
    begin
      t = 0;
      // wait for idle output and ready
      while ((outValid !== 1'b0 || inReady !== 1'b1) && t < 100) begin
        @(negedge clock); t = t + 1;
      end
      if (inReady !== 1'b1) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] inReady timeout");
      e = model(c);
      e16 = e[15:0];
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      got = 0; t = 0;
      // outValid may already be high at this negedge
      while (!got && t < 100) begin
        if (outValid === 1'b1) got = 1;
        else begin @(negedge clock); t = t + 1; end
      end
      if (!got) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid timeout code %0d", c);
      if (outSamp !== e16)
        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] code %0d (idx model %0d) got %0d exp %0d",
               c, idx, $signed(outSamp), $signed(e16));
      idle(3);
    end
  endtask

  task load(input integer p, input integer base);
    begin
      idle(3);
      inPredictSamp = p[15:0]; inStepIndex = base[6:0]; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      pred = p; idx = base;
      idle(3);
    end
  endtask

  integer c, k, base;
  integer bases [0:5];
  initial begin
    bases[0]=40; bases[1]=0; bases[2]=88; bases[3]=10; bases[4]=85; bases[5]=2;
    repeat (3) @(negedge clock);
    reset = 0;
    idle(4);
    for (k = 0; k < 6; k = k + 1) begin
      base = bases[k];
      for (c = 0; c < 8; c = c + 1) begin
        load(0, base);
        send(c[3:0]);
        send(4'b0000);  // probe step size after delta
        send(4'b0100);
        send(4'b1000);
      end
    end
    // consecutive codes without reload
    load(0, 40);
    for (c = 0; c < 16; c = c + 1) send(c[3:0]);
    $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
    $finish;
  end
endmodule
