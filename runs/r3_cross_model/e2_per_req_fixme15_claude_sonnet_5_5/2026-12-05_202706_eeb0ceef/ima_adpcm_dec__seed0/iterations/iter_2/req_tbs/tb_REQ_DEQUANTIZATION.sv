module tb_REQ_DEQUANTIZATION;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;
  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));
  always #5 clock=~clock;

  integer stab [0:88];
  initial begin
    stab[0]=7;stab[1]=8;stab[2]=9;stab[3]=10;stab[4]=11;stab[5]=12;stab[6]=13;stab[7]=14;
    stab[8]=16;stab[9]=17;stab[10]=19;stab[11]=21;stab[12]=23;stab[13]=25;stab[14]=28;stab[15]=31;
    stab[16]=34;stab[17]=37;stab[18]=41;stab[19]=45;stab[20]=50;stab[21]=55;stab[22]=60;stab[23]=66;
    stab[24]=73;stab[25]=80;stab[26]=88;stab[27]=97;stab[28]=107;stab[29]=118;stab[30]=130;stab[31]=143;
    stab[32]=157;stab[33]=173;stab[34]=190;stab[35]=209;stab[36]=230;stab[37]=253;stab[38]=279;stab[39]=307;
    stab[40]=337;stab[41]=371;stab[42]=408;stab[43]=449;stab[44]=494;stab[45]=544;stab[46]=598;stab[47]=658;
    stab[48]=724;stab[49]=796;stab[50]=876;stab[51]=963;stab[52]=1060;stab[53]=1166;stab[54]=1282;stab[55]=1411;
    stab[56]=1552;stab[57]=1707;stab[58]=1878;stab[59]=2066;stab[60]=2272;stab[61]=2499;stab[62]=2749;stab[63]=3024;
    stab[64]=3327;stab[65]=3660;stab[66]=4026;stab[67]=4428;stab[68]=4871;stab[69]=5358;stab[70]=5894;stab[71]=6484;
    stab[72]=7132;stab[73]=7845;stab[74]=8630;stab[75]=9493;stab[76]=10442;stab[77]=11487;stab[78]=12635;stab[79]=13899;
    stab[80]=15289;stab[81]=16818;stab[82]=18500;stab[83]=20350;stab[84]=22385;stab[85]=24623;stab[86]=27086;stab[87]=29794;stab[88]=32767;
  end

  function integer fdiv8(input integer a);
    begin
      if (a >= 0) fdiv8 = a/8;
      else fdiv8 = -((-a+7)/8);
    end
  endfunction

  task idle(input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) @(posedge clock);
      #1;
    end
  endtask

  task run(input [3:0] c, input integer idx, input integer p0);
    integer st, num, e8, lo, hi, got, n;
    reg [15:0] p16;
    reg [6:0] i7;
    begin
      st = stab[idx];
      num = st * (2*(c & 4'h7) + 1);
      e8 = c[3] ? (p0*8 - num) : (p0*8 + num);
      lo = fdiv8(e8);
      hi = (e8 - lo*8 == 0) ? lo : lo + 1;
      p16 = p0; i7 = idx;
      // reset for a clean state
      @(posedge clock); #1;
      reset=1; inValid=0; inStateLoad=0;
      idle(2);
      reset=0;
      idle(3);
      // load state
      inStateLoad=1; inPredictSamp=p16; inStepIndex=i7;
      idle(1);
      inStateLoad=0;
      idle(4);
      n=0;
      while(!inReady && n<20) begin idle(1); n=n+1; end
      if(!inReady) $fatal(1,"FAIL: [REQ_DEQUANTIZATION] inReady never high code=%0d idx=%0d",c,idx);
      inPCM=c; inValid=1;
      @(posedge clock); #1;
      inValid=0; inPCM=0;
      n=0;
      while(!outValid && n<20) begin @(posedge clock); #1; n=n+1; end
      if(!outValid) $fatal(1,"FAIL: [REQ_DEQUANTIZATION] no outValid code=%0d idx=%0d",c,idx);
      got = $signed(outSamp);
      if(got < lo || got > hi)
        $fatal(1,"FAIL: [REQ_DEQUANTIZATION] code=%0d idx=%0d p0=%0d got=%0d exp=[%0d,%0d]",c,idx,p0,got,lo,hi);
      idle(3);
    end
  endtask

  integer m, s, k, q;
  integer idxs [0:5];
  integer preds [0:1];
  reg [3:0] code;
  initial begin
    idxs[0]=0; idxs[1]=8; idxs[2]=20; idxs[3]=40; idxs[4]=56; idxs[5]=60;
    preds[0]=1000; preds[1]=-1000;
    repeat(3) @(posedge clock);
    #1;
    for(q=0;q<2;q=q+1)
      for(k=0;k<6;k=k+1)
        for(m=0;m<8;m=m+1)
          for(s=0;s<2;s=s+1) begin
            code = {s[0], m[2:0]};
            run(code, idxs[k], preds[q]);
          end
    $display("PASS: [REQ_DEQUANTIZATION]");
    $finish;
  end
endmodule
