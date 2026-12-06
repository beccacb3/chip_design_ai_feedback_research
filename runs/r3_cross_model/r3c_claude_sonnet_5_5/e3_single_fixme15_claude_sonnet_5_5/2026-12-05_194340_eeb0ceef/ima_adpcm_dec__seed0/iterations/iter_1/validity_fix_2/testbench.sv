`timescale 1ns/1ps
module tb;
  reg clock = 0, reset = 0, inValid = 0, inStateLoad = 0;
  reg [3:0] inPCM = 0;
  reg [15:0] inPredictSamp = 0;
  reg [6:0] inStepIndex = 0;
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

  function integer sat16(input integer v);
    begin
      if (v > 32767) sat16 = 32767;
      else if (v < -32768) sat16 = -32768;
      else sat16 = v;
    end
  endfunction

  integer m_pred, m_step, m_idx;
  reg m_pv, m_ov, known;
  reg [15:0] m_c0, m_c1, m_c2; // accepted output candidates

  always @(posedge clock) begin : model
    integer deq, pre, delta, nidx, nstep, npred, npv, nov, c, t, r, b2;
    reg [15:0] n0, n1, n2;
    c = inPCM[2:0];
    deq = m_step;
    if (inPCM[0]) deq = deq + 2*m_step;
    if (inPCM[1]) deq = deq + 4*m_step;
    if (inPCM[2]) deq = deq + 8*m_step;
    pre = inPCM[3] ? (m_pred - deq) : (m_pred + deq);
    if (c < 4) delta = -1; else delta = 2*(c-3);
    nstep = (m_idx >= 0 && m_idx <= 88) ? tbl[m_idx] : 32767;
    npred = m_pred; npv = 0; nidx = m_idx; nov = 0;
    n0 = m_c0; n1 = m_c1; n2 = m_c2;
    if (reset) begin
      npred = 0; npv = 0; nov = 0; nidx = 0;
      n0 = 0; n1 = 0; n2 = 0;
    end else begin
      if (m_pv) begin
        t = (m_pred >>> 3);
        b2 = ((m_pred & 4) != 0) ? 1 : 0;
        r = t + b2;
        t = sat16(t);
        n0 = sat16(r);      // rounded, saturated
        n1 = t;             // truncated
        n2 = r;             // rounded, wrapped to 16 bits
        nov = 1;
      end
      if (inStateLoad) begin
        npred = $signed(inPredictSamp) * 8; npv = 0; nidx = inStepIndex;
      end else if (inValid) begin
        if (pre > 262143) npred = 262143;
        else if (pre < -262144) npred = -262144;
        else npred = pre;
        npv = 1;
        nidx = m_idx + delta;
        if (nidx < 0) nidx = 0;
        if (nidx > 88) nidx = 88;
      end
    end
    m_pred = npred; m_pv = npv; m_idx = nidx; m_step = nstep; m_ov = nov;
    m_c0 = n0; m_c1 = n1; m_c2 = n2;
  end

  always @(negedge clock) if (known) begin
    if (inReady !== !m_pv) $fatal(1, "FAIL: [REQ_INPUT_READY] inReady=%b exp=%b", inReady, !m_pv);
    if (outValid !== m_ov) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] [REQ_OUTPUT_GENERATION] outValid=%b exp=%b", outValid, m_ov);
    if (outSamp !== m_c0 && outSamp !== m_c1 && outSamp !== m_c2)
      $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] [REQ_PREDICTOR_UPDATE] [REQ_DEQUANTIZATION] outSamp=%h exp=%h/%h/%h", outSamp, m_c0, m_c1, m_c2);
  end

  task cyc(input r, input ld, input v, input [3:0] p, input [15:0] ps, input [6:0] si);
    begin
      @(negedge clock);
      #1;
      reset = r; inStateLoad = ld; inValid = v; inPCM = p; inPredictSamp = ps; inStepIndex = si;
    end
  endtask

  task idle(input integer n);
    integer k;
    begin for (k = 0; k < n; k = k + 1) cyc(0,0,0,0,0,0); end
  endtask

  task load(input [15:0] ps, input [6:0] si);
    begin cyc(0,1,0,0,ps,si); idle(2); end
  endtask

  task dec(input [3:0] p);
    begin cyc(0,0,1,p,0,0); idle(3); end
  endtask

  integer i, j, rr;
  initial begin
    known = 0; m_pred = 0; m_step = 7; m_idx = 0; m_pv = 0; m_ov = 0;
    m_c0 = 0; m_c1 = 0; m_c2 = 0;
    reset = 1;
    @(posedge clock); @(posedge clock);
    #1;
    known = 1;
    cyc(1,0,0,0,16'h1234,5); idle(3);
    for (j = 0; j < 6; j = j + 1) begin
      for (i = 0; i < 16; i = i + 1) begin
        case (j)
          0: load(16'h0000, 7'd0);
          1: load(16'h1000, 7'd40);
          2: load(16'hF000, 7'd88);
          3: load(16'h7FFF, 7'd88);
          4: load(16'h8000, 7'd88);
          default: load(16'h0123, 7'd100 + i);
        endcase
        dec(i[3:0]);
      end
    end
    for (i = 0; i < 128; i = i + 1) begin load(16'h0010, i[6:0]); dec(4'd5); dec(4'd0); end
    load(16'h0, 7'd2); for (i = 0; i < 6; i = i + 1) dec(4'd0);
    load(16'h0, 7'd80); for (i = 0; i < 12; i = i + 1) dec(4'd7);
    load(16'h7000, 7'd88); for (i = 0; i < 4; i = i + 1) dec(4'd7);
    load(16'h9000, 7'd88); for (i = 0; i < 4; i = i + 1) dec(4'd15);
    cyc(0,1,1,4'd7,16'h0555,7'd20); idle(3); dec(4'd3);
    load(16'h0100, 7'd30);
    for (i = 0; i < 20; i = i + 1) cyc(0,0,1,i[3:0],0,0);
    idle(4);
    cyc(0,0,1,4'd6,0,0); cyc(1,0,1,4'd6,0,0); idle(4);
    for (i = 0; i < 4000; i = i + 1) begin
      rr = $urandom_range(0, 99);
      cyc(rr < 2, rr >= 2 && rr < 8, $urandom_range(0,3) != 0, $urandom, $urandom, $urandom);
    end
    idle(4);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
