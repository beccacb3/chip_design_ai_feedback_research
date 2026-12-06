`timescale 1ns/1ps
module tb;
  reg clock=0, reset=0, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;
  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));
  always #5 clock=~clock;

  integer tbl [0:88];
  initial begin
    tbl[0]=7;tbl[1]=8;tbl[2]=9;tbl[3]=10;tbl[4]=11;tbl[5]=12;tbl[6]=13;tbl[7]=14;
    tbl[8]=16;tbl[9]=17;tbl[10]=19;tbl[11]=21;tbl[12]=23;tbl[13]=25;tbl[14]=28;
    tbl[15]=31;tbl[16]=34;tbl[17]=37;tbl[18]=41;tbl[19]=45;tbl[20]=50;tbl[21]=55;
    tbl[22]=60;tbl[23]=66;tbl[24]=73;tbl[25]=80;tbl[26]=88;tbl[27]=97;tbl[28]=107;
    tbl[29]=118;tbl[30]=130;tbl[31]=143;tbl[32]=157;tbl[33]=173;tbl[34]=190;
    tbl[35]=209;tbl[36]=230;tbl[37]=253;tbl[38]=279;tbl[39]=307;tbl[40]=337;
    tbl[41]=371;tbl[42]=408;tbl[43]=449;tbl[44]=494;tbl[45]=544;tbl[46]=598;
    tbl[47]=658;tbl[48]=724;tbl[49]=796;tbl[50]=876;tbl[51]=963;tbl[52]=1060;
    tbl[53]=1166;tbl[54]=1282;tbl[55]=1411;tbl[56]=1552;tbl[57]=1707;tbl[58]=1878;
    tbl[59]=2066;tbl[60]=2272;tbl[61]=2499;tbl[62]=2749;tbl[63]=3024;tbl[64]=3327;
    tbl[65]=3660;tbl[66]=4026;tbl[67]=4428;tbl[68]=4871;tbl[69]=5358;tbl[70]=5894;
    tbl[71]=6484;tbl[72]=7132;tbl[73]=7845;tbl[74]=8630;tbl[75]=9493;tbl[76]=10442;
    tbl[77]=11487;tbl[78]=12635;tbl[79]=13899;tbl[80]=15289;tbl[81]=16818;
    tbl[82]=18500;tbl[83]=20350;tbl[84]=22385;tbl[85]=24623;tbl[86]=27086;
    tbl[87]=29794;tbl[88]=32767;
  end

  integer mPred, mIdx, mStep, mPV, mOut, mOV;
  integer d, pre, ni, dl, k, errs, n;
  reg known;

  function integer lookup(input integer i);
    if (i>=0 && i<=88) lookup=tbl[i]; else lookup=32767;
  endfunction

  always @(posedge clock) begin
    // model uses pre-edge inputs
    d = (mStep>>3) + (inPCM[0]?(mStep>>2):0) + (inPCM[1]?(mStep>>1):0) + (inPCM[2]?mStep:0);
    pre = inPCM[3] ? mPred-d : mPred+d;
    case (inPCM[2:0]) 4:dl=2; 5:dl=4; 6:dl=6; 7:dl=8; default:dl=-1; endcase
    ni = mIdx+dl; if (ni<0) ni=0; if (ni>88) ni=88;
    // outputs from predictor
    if (reset) begin
      mPred=0; mPV=0; mOut=0; mOV=0; mIdx=0; known=1;
    end else begin
      if (mPV) begin mOut=mPred>>>3; if (mOut>32767) mOut=32767; if (mOut<-32768) mOut=-32768; mOV=1; end
      else mOV=0;
      if (inStateLoad) begin
        mPred=$signed(inPredictSamp)*8; mPV=0; mIdx=inStepIndex;
      end else if (inValid) begin
        if (pre>262143) mPred=262143; else if (pre<-262144) mPred=-262144; else mPred=pre;
        mPV=1; mIdx=ni;
      end else mPV=0;
    end
    mStep = lookup(mIdx);
  end

  task chk(input [127:0] tag);
    reg [15:0] e;
    begin
      #1;
      if (known) begin
        e = mOut[15:0];
        if (outValid !== mOV[0]) $fatal(1,"FAIL: [REQ_OUTPUT_GENERATION] outValid mismatch %0s",tag);
        if (mOV && outSamp !== e) $fatal(1,"FAIL: [REQ_PREDICTOR_UPDATE] outSamp %h exp %h %0s",outSamp,e,tag);
        if (!mOV && outSamp !== e) $fatal(1,"FAIL: [REQ_OUTPUT_INVALID] outSamp %h exp %h %0s",outSamp,e,tag);
        if (inReady !== !mPV) $fatal(1,"FAIL: [REQ_INPUT_READY] inReady mismatch %0s",tag);
      end
    end
  endtask

  task cyc(input r, input ld, input v, input [3:0] c, input [15:0] ps, input [6:0] si);
    begin
      @(negedge clock);
      reset=r; inStateLoad=ld; inValid=v; inPCM=c; inPredictSamp=ps; inStepIndex=si;
      @(posedge clock); chk("cyc");
    end
  endtask

  initial begin
    known=0; mPred=0; mIdx=0; mStep=7; mPV=0; mOut=0; mOV=0;
    cyc(1,0,0,0,0,0);
    cyc(1,0,0,0,0,0);
    cyc(0,0,0,0,0,0);
    // [REQ_RESET_INIT] outputs zero
    if (outSamp!==0 || outValid!==0 || inReady!==1) $fatal(1,"FAIL: [REQ_RESET_INIT] reset state");
    // all codes at index 0 and various indices
    for (n=0;n<8;n=n+1) begin
      cyc(0,1,0,0,16'h1000,n*11);
      cyc(0,0,0,0,0,0);
      for (k=0;k<16;k=k+1) begin
        cyc(0,0,1,k[3:0],0,0);
        cyc(0,0,0,0,0,0);
        cyc(0,0,0,0,0,0);
      end
    end
    // state loads: positive, negative, zero, priority over valid
    cyc(0,1,1,4'h7,16'h7FFF,88);
    cyc(0,0,0,0,0,0); cyc(0,0,0,0,0,0);
    cyc(0,1,0,0,16'h8000,5);
    cyc(0,0,0,0,0,0);
    cyc(0,1,0,0,16'h0000,0);
    cyc(0,0,0,0,0,0);
    // overflow positive/negative via repeated large codes
    cyc(0,1,0,0,16'h7000,88); cyc(0,0,0,0,0,0);
    for (k=0;k<6;k=k+1) cyc(0,0,1,4'h7,0,0);
    cyc(0,0,0,0,0,0); cyc(0,0,0,0,0,0);
    cyc(0,1,0,0,16'h9000,88); cyc(0,0,0,0,0,0);
    for (k=0;k<6;k=k+1) cyc(0,0,1,4'hF,0,0);
    cyc(0,0,0,0,0,0); cyc(0,0,0,0,0,0);
    // step index underflow / overflow / table sweep
    cyc(0,1,0,0,0,0); cyc(0,0,0,0,0,0);
    for (k=0;k<5;k=k+1) cyc(0,0,1,4'h0,0,0);
    for (k=0;k<50;k=k+1) cyc(0,0,1,4'h7,0,0);
    for (k=0;k<89;k=k+1) begin
      cyc(0,1,0,0,16'h0100,k); cyc(0,0,1,4'h3,0,0); cyc(0,0,0,0,0,0);
    end
    // out-of-range indices
    for (k=89;k<128;k=k+7) begin
      cyc(0,1,0,0,16'h0100,k); cyc(0,0,0,0,0,0);
      cyc(0,0,1,4'h5,0,0); cyc(0,0,0,0,0,0); cyc(0,0,0,0,0,0);
    end
    // reset mid-operation
    cyc(0,0,1,4'h6,0,0);
    cyc(1,0,1,4'h6,0,0);
    cyc(0,0,0,0,0,0);
    if (outSamp!==0 || outValid!==0) $fatal(1,"FAIL: [REQ_RESET_INIT] reset after activity");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
