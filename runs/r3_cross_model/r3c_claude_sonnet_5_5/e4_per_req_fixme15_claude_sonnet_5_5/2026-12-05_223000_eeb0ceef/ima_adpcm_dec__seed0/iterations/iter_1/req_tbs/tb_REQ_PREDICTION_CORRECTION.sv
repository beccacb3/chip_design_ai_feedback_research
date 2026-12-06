module tb_REQ_PREDICTION_CORRECTION;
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
  integer idxtab [0:15];
  integer pred, idx;

  task init_tab;
    integer i;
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
      for (i=0;i<89;i=i+1) steptab[i]=t[i];
      for (i=0;i<8;i=i+1) begin
        idxtab[i] = (i<4) ? -1 : (i==4?2:(i==5?4:(i==6?6:8)));
        idxtab[i+8] = idxtab[i];
      end
    end
  endtask

  task idle(input integer n);
    integer q;
    begin
      for (q=0;q<n;q=q+1) @(negedge clock);
    end
  endtask

  // Load state via inStateLoad, then let the step lookup settle
  task load(input [15:0] p, input [6:0] ix);
    begin
      @(negedge clock);
      inValid = 0;
      inPredictSamp = p; inStepIndex = ix; inStateLoad = 1;
      @(negedge clock);
      inStateLoad = 0;
      inPredictSamp = 16'h0; inStepIndex = 7'h0;
      pred = $signed(p); idx = ix;
      idle(6);
    end
  endtask

  task decode(input [3:0] c);
    integer step, diff, k, w;
    reg [15:0] expv;
    reg got;
    begin
      step = steptab[idx];
      diff = step >> 3;
      if (c[0]) diff = diff + (step>>2);
      if (c[1]) diff = diff + (step>>1);
      if (c[2]) diff = diff + step;
      if (c[3]) pred = pred - diff; else pred = pred + diff;
      if (pred > 32767) pred = 32767;
      if (pred < -32768) pred = -32768;
      idx = idx + idxtab[c];
      if (idx < 0) idx = 0;
      if (idx > 88) idx = 88;
      expv = pred[15:0];
      got = 0;
      // wait for ready
      w = 0;
      while (inReady !== 1'b1 && w < 20) begin @(negedge clock); w = w + 1; end
      if (inReady !== 1'b1) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] inReady never asserted");
      inPCM = c; inValid = 1;
      @(negedge clock);   // accepted at the posedge in between
      inValid = 0;
      inPCM = 4'h0;
      for (k=0; k<10 && !got; k=k+1) begin
        if (outValid === 1'b1) got = 1; else @(negedge clock);
      end
      if (!got) $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outValid not seen for code %0d", c);
      if (outSamp !== expv)
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] code %0d got %0d exp %0d", c, $signed(outSamp), $signed(expv));
      idle(4);
    end
  endtask

  integer i, j;
  initial begin
    init_tab;
    repeat (3) @(negedge clock);
    reset = 0;
    idle(3);
    // add / subtract at various predictors and step indices
    for (j=0;j<4;j=j+1) begin
      case (j)
        0: load(16'd0, 7'd20);
        1: load(16'd1000, 7'd40);
        2: load(16'hF000, 7'd10);
        default: load(16'd0, 7'd0);
      endcase
      for (i=0;i<16;i=i+1) decode(i[3:0]);
    end
    // sign-specific pairs (add then subtract same magnitude)
    load(16'd500, 7'd30);
    decode(4'd4); decode(4'd12); decode(4'd2); decode(4'd10);
    // saturation
    load(16'd32000, 7'd80);
    decode(4'd7); decode(4'd7);
    load(16'h8100, 7'd80);
    decode(4'd15); decode(4'd15);
    $display("PASS: [REQ_PREDICTION_CORRECTION]");
    $finish;
  end
endmodule
