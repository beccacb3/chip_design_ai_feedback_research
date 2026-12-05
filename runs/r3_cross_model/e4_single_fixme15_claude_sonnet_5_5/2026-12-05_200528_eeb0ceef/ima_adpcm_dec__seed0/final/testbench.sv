`timescale 1ns/1ps
module tb;
  reg clock = 0;
  reg reset = 1;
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

  // reference model state
  integer m_pred, m_idx, m_ss, dq, np, ni, mag, dl, sh, pa, pb;
  integer m_outA, m_outB;
  reg m_pv, m_ov, m_rstd, m_sat;
  reg chk_en;
  reg [18:0] dpred;
  initial begin
    m_pred=0; m_idx=0; m_ss=7; m_outA=0; m_outB=0; m_pv=0; m_ov=0;
    m_rstd=0; m_sat=0; chk_en=0;
  end

  function integer clamp16(input integer v);
    begin
      if (v > 32767) clamp16 = 32767;
      else if (v < -32768) clamp16 = -32768;
      else clamp16 = v;
    end
  endfunction

  always @(posedge clock) begin
    if (m_idx >= 0 && m_idx <= 88) m_ss = tbl[m_idx]; else m_ss = 32767;
    m_sat = 0;
    if (reset) begin
      m_pred=0; m_pv=0; m_outA=0; m_outB=0; m_ov=0; m_idx=0; m_rstd=1;
      chk_en = 1;
    end else begin
      m_rstd = 0;
      m_ov = m_pv;
      if (m_pv) begin
        sh = m_pred >>> 3;
        pa = sh;                          // truncated
        pb = sh + ((m_pred >>> 2) & 1);   // rounded
        m_outA = clamp16(pa);
        m_outB = clamp16(pb);
      end
      if (inStateLoad) begin
        m_pred = $signed(inPredictSamp) * 8;
        m_pv = 0;
        m_idx = inStepIndex;
      end else if (inValid) begin
        mag = inPCM[2:0];
        dq = m_ss * (2*mag + 1);
        if (inPCM[3]) np = m_pred - dq; else np = m_pred + dq;
        if (np > 262143) begin np = 262143; m_sat = 1; end
        if (np < -262144) begin np = -262144; m_sat = 1; end
        m_pred = np;
        m_pv = 1;
        case (mag)
          0,1,2,3: dl = -1;
          4: dl = 2;
          5: dl = 4;
          6: dl = 6;
          default: dl = 8;
        endcase
        ni = m_idx + dl;
        if (ni < 0) ni = 0;
        if (ni > 88) ni = 88;
        m_idx = ni;
      end else m_pv = 0;
    end
  end

  // checker at negedge
  reg [15:0] expA, expB;
  always @(negedge clock) begin
    if (chk_en) begin
      expA = m_outA[15:0];
      expB = m_outB[15:0];
      if (inReady !== !m_pv)
        $fatal(1, "FAIL: [REQ_INPUT_READY] inReady=%b expected %b", inReady, !m_pv);
      if (outValid !== m_ov)
        $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid=%b expected %b", outValid, m_ov);
      if (m_rstd && outSamp !== 16'h0000)
        $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp=%h expected 0 after reset", outSamp);
      if (m_ov && outSamp !== expA && outSamp !== expB)
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outSamp=%h expected %h or %h", outSamp, expA, expB);
      // after saturation, resync model predictor to DUT's saturated value
      if (m_sat) begin
        dpred = dut.predictorSamp;
        m_pred = $signed(dpred);
      end
    end
  end

  task cyc(input rst, input ld, input v, input [3:0] c, input [15:0] p, input [6:0] ix);
    begin
      @(negedge clock);
      reset = rst; inStateLoad = ld; inValid = v; inPCM = c;
      inPredictSamp = p; inStepIndex = ix;
    end
  endtask

  task idle(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) cyc(0,0,0,4'h0,16'h0,7'h0);
    end
  endtask

  task do_load(input [15:0] p, input [6:0] ix);
    begin
      cyc(0,1,0,4'h0,p,ix);
      idle(3);
    end
  endtask

  task do_dec(input [3:0] c);
    begin
      cyc(0,0,1,c,16'h0,7'h0);
      idle(3);
    end
  endtask

  integer i, j, r;
  reg [15:0] rp;
  reg [6:0] ri;

  initial begin
    reset = 1;
    repeat (3) @(negedge clock);
    idle(3);

    do_load(16'h1234, 7'd20);
    do_dec(4'h5);
    cyc(1,0,0,4'h0,16'h0,7'h0);
    idle(3);
    cyc(1,0,1,4'h7,16'h5555,7'd30); // reset priority
    idle(3);

    // each code at several step indices
    for (j = 0; j < 7; j = j + 1) begin
      ri = (j==0) ? 0 : (j==1) ? 1 : (j==2) ? 10 : (j==3) ? 44 : (j==4) ? 87 : (j==5) ? 88 : 100;
      for (i = 0; i < 16; i = i + 1) begin
        do_load(16'h0100, ri);
        do_dec(i[3:0]);
      end
    end
    do_load(16'h0000, 7'd127); do_dec(4'h7); do_dec(4'h7);
    do_load(16'h0000, 7'd89);  do_dec(4'h0); do_dec(4'h3);
    do_load(16'h0, 7'd0); do_dec(4'h0); do_dec(4'h1);
    do_load(16'h0, 7'd85); for (i = 0; i < 6; i = i + 1) do_dec(4'h7);
    do_load(16'h7FFF, 7'd88); for (i = 0; i < 3; i = i + 1) do_dec(4'h7);
    do_load(16'h8000, 7'd88); for (i = 0; i < 3; i = i + 1) do_dec(4'hF);
    do_load(16'h0000, 7'd0); do_dec(4'h0); do_dec(4'h8);
    // load priority over valid
    cyc(0,1,1,4'h7,16'h0777,7'd40);
    idle(4);
    do_dec(4'h2);
    // back-to-back valid inputs
    cyc(0,0,1,4'h6,16'h0,7'h0);
    cyc(0,0,1,4'h6,16'h0,7'h0);
    cyc(0,0,1,4'h3,16'h0,7'h0);
    idle(4);
    // random region
    for (i = 0; i < 400; i = i + 1) begin
      r = $urandom;
      rp = $urandom;
      ri = $urandom;
      if (i % 8 == 0) begin
        rp = {{4{rp[11]}}, rp[11:0]} & 16'h1FFF;
        if (r[4]) rp = ~rp & 16'h1FFF | 16'hE000;
        do_load(rp, ri % 50);
      end else if (r[3:0] == 2) begin
        cyc(0,0,0,r[7:4],rp,ri); idle(2);
      end else begin
        do_dec(r[11:8]);
      end
    end
    idle(5);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
