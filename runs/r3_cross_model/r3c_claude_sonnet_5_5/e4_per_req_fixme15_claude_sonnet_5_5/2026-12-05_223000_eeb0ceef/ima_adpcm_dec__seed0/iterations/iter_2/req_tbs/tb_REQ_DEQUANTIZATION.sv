module tb_REQ_DEQUANTIZATION;
  reg clock=0, reset=1, inValid=0, inStateLoad=0;
  reg [3:0] inPCM=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  wire inReady, outValid;
  wire [15:0] outSamp;
  integer steptab [0:88];
  integer i, k, s;
  integer idxs [0:5];
  integer pds [0:3];

  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));

  always #5 clock = ~clock;

  task init_tab;
    integer t [0:88];
    integer q;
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
      for (q=0;q<89;q=q+1) steptab[q]=t[q];
    end
  endtask

  function integer calc_diff(input integer step, input [3:0] c);
    integer d;
    begin
      d = step >>> 3;
      if (c[0]) d = d + (step >>> 2);
      if (c[1]) d = d + (step >>> 1);
      if (c[2]) d = d + step;
      calc_diff = d;
    end
  endfunction

  task run(input integer idx, input integer p, input [3:0] c);
    integer step, d, ex, got, w, sres;
    reg [15:0] res;
    reg [15:0] pv;
    reg [6:0] iv;
    begin
      pv = p;
      iv = idx;
      step = steptab[idx];
      d = calc_diff(step, c);
      ex = c[3] ? (p - d) : (p + d);
      if (ex > 32767) ex = 32767;
      if (ex < -32768) ex = -32768;
      // reset to clean state
      @(negedge clock);
      reset=1; inValid=0; inStateLoad=0;
      @(negedge clock);
      @(negedge clock);
      reset=0;
      @(negedge clock);
      // load state
      inStateLoad=1; inValid=0; inPredictSamp=pv; inStepIndex=iv;
      @(negedge clock);
      inStateLoad=0;
      @(negedge clock);
      // single valid pulse
      inValid=1; inPCM=c;
      got=0; res=0;
      @(posedge clock); #1;
      if (outValid) begin got=1; res=outSamp; end
      @(negedge clock);
      inValid=0;
      for (w=0; w<8 && got==0; w=w+1) begin
        @(posedge clock); #1;
        if (outValid) begin got=1; res=outSamp; end
      end
      if (got==0) $fatal(1,"FAIL: [REQ_DEQUANTIZATION] no outValid idx=%0d code=%0d",idx,c);
      sres = $signed(res);
      if (sres !== ex)
        $fatal(1,"FAIL: [REQ_DEQUANTIZATION] idx=%0d code=%0d pred=%0d got=%0d exp=%0d",idx,c,p,sres,ex);
      repeat(3) @(negedge clock);
    end
  endtask

  initial begin
    init_tab;
    idxs[0]=0; idxs[1]=10; idxs[2]=30; idxs[3]=40; idxs[4]=50; idxs[5]=20;
    pds[0]=0; pds[1]=1000; pds[2]=-2000; pds[3]=2000;
    repeat(3) @(negedge clock);
    reset=0;
    repeat(3) @(negedge clock);
    for (i=0;i<6;i=i+1)
      for (k=0;k<8;k=k+1)
        for (s=0;s<4;s=s+1) begin
          run(idxs[i], pds[s], k);
          run(idxs[i], pds[s], k+8);
        end
    inValid=0;
    $display("PASS: [REQ_DEQUANTIZATION]");
    $finish;
  end
endmodule
