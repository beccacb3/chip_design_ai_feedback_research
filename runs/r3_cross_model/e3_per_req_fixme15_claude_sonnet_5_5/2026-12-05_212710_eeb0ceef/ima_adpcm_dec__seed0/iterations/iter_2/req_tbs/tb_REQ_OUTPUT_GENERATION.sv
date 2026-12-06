module tb_REQ_OUTPUT_GENERATION;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock = ~clock;

  integer steptab [0:88];
  integer deltab [0:7];
  integer pred, idx;
  integer nsatpos=0, nsatneg=0, nnorm=0;

  initial begin
    steptab[0]=7; steptab[1]=8; steptab[2]=9; steptab[3]=10; steptab[4]=11;
    steptab[5]=12; steptab[6]=13; steptab[7]=14; steptab[8]=16; steptab[9]=17;
    steptab[10]=19; steptab[11]=21; steptab[12]=23; steptab[13]=25; steptab[14]=28;
    steptab[15]=31; steptab[16]=34; steptab[17]=37; steptab[18]=41; steptab[19]=45;
    steptab[20]=50; steptab[21]=55; steptab[22]=60; steptab[23]=66; steptab[24]=73;
    steptab[25]=80; steptab[26]=88; steptab[27]=97; steptab[28]=107; steptab[29]=118;
    steptab[30]=130; steptab[31]=143; steptab[32]=157; steptab[33]=173; steptab[34]=190;
    steptab[35]=209; steptab[36]=230; steptab[37]=253; steptab[38]=279; steptab[39]=307;
    steptab[40]=337; steptab[41]=371; steptab[42]=408; steptab[43]=449; steptab[44]=494;
    steptab[45]=544; steptab[46]=598; steptab[47]=658; steptab[48]=724; steptab[49]=796;
    steptab[50]=876; steptab[51]=963; steptab[52]=1060; steptab[53]=1166; steptab[54]=1282;
    steptab[55]=1411; steptab[56]=1552; steptab[57]=1707; steptab[58]=1878; steptab[59]=2066;
    steptab[60]=2272; steptab[61]=2499; steptab[62]=2749; steptab[63]=3024; steptab[64]=3327;
    steptab[65]=3660; steptab[66]=4026; steptab[67]=4428; steptab[68]=4871; steptab[69]=5358;
    steptab[70]=5894; steptab[71]=6484; steptab[72]=7132; steptab[73]=7845; steptab[74]=8630;
    steptab[75]=9493; steptab[76]=10442; steptab[77]=11487; steptab[78]=12635; steptab[79]=13899;
    steptab[80]=15289; steptab[81]=16818; steptab[82]=18500; steptab[83]=20350; steptab[84]=22385;
    steptab[85]=24623; steptab[86]=27086; steptab[87]=29794; steptab[88]=32767;
    deltab[0]=-1; deltab[1]=-1; deltab[2]=-1; deltab[3]=-1;
    deltab[4]=2; deltab[5]=4; deltab[6]=6; deltab[7]=8;
  end

  task load(input integer p, input integer i);
    begin
      @(negedge clock);
      inPredictSamp = p[15:0]; inStepIndex = i[6:0]; inStateLoad = 1; inValid = 0;
      @(negedge clock);
      inStateLoad = 0;
      pred = p; idx = i;
      repeat (3) @(negedge clock);
    end
  endtask

  task send(input [3:0] c);
    integer step, diff, exp_raw, got, err, w;
    reg found;
    begin
      step = steptab[idx];
      diff = step >>> 3;
      if (c[0]) diff = diff + (step >>> 2);
      if (c[1]) diff = diff + (step >>> 1);
      if (c[2]) diff = diff + step;
      if (c[3]) exp_raw = pred - diff; else exp_raw = pred + diff;
      idx = idx + deltab[c[2:0]];
      if (idx < 0) idx = 0;
      if (idx > 88) idx = 88;
      @(negedge clock);
      inPCM = c; inValid = 1;
      @(posedge clock);
      while (!inReady) @(posedge clock);
      @(negedge clock);
      inValid = 0;
      found = 0; w = 0;
      while (!found && w < 12) begin
        if (outValid === 1'b1) found = 1;
        else begin @(negedge clock); w = w + 1; end
      end
      if (!found) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid never asserted");
      got = $signed(outSamp);
      if (exp_raw > 32769) begin
        if (outSamp !== 16'h7fff)
          $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] positive overflow not saturated: got %0d exp_raw %0d", got, exp_raw);
        nsatpos = nsatpos + 1;
        pred = 32767;
      end else if (exp_raw < -32770) begin
        if (outSamp !== 16'h8000)
          $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] negative overflow not saturated: got %0d exp_raw %0d", got, exp_raw);
        nsatneg = nsatneg + 1;
        pred = -32768;
      end else begin
        err = got - exp_raw;
        if (err < 0) err = -err;
        if (exp_raw > 32767 || exp_raw < -32768) begin
          if (err > 2 && !(got == 32767 || got == -32768))
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] borderline out %0d exp %0d", got, exp_raw);
        end else if (err > 2)
          $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] out %0d exp %0d", got, exp_raw);
        nnorm = nnorm + 1;
        pred = got;
      end
      repeat (5) @(negedge clock);
    end
  endtask

  integer k;
  initial begin
    repeat (3) @(negedge clock);
    reset = 0;
    repeat (2) @(negedge clock);
    // normal outputs
    load(0, 20);
    send(4'h3); send(4'h5); send(4'hB); send(4'h9); send(4'h0); send(4'h7);
    load(-1000, 10);
    for (k = 0; k < 16; k = k + 1) send(k[3:0]);
    load(1234, 30);
    send(4'h2); send(4'hA); send(4'h1);
    // positive overflow (raw kept within 32768..65535), reload before each
    load(32767, 40); send(4'h7);
    load(32767, 40); send(4'h6);
    load(30000, 70); send(4'h7);
    load(30000, 70); send(4'h4);
    load(32000, 70); send(4'h5);
    load(20000, 80); send(4'h7);
    // negative overflow
    load(-32768, 60); send(4'hF);
    load(-30000, 80); send(4'hE);
    load(-32768, 40); send(4'hF);
    // normal again after saturation
    load(0, 30);
    send(4'h2); send(4'h1); send(4'hA);
    if (nsatpos == 0) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] positive saturation not exercised");
    if (nnorm == 0) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal output not exercised");
    $display("PASS: [REQ_OUTPUT_GENERATION]");
    $finish;
  end
endmodule
