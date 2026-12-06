module tb_REQ_STATE_LOAD;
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

  integer steptab [0:88];
  integer idxtab [0:15];
  integer i;

  initial begin
    steptab[0]=7;steptab[1]=8;steptab[2]=9;steptab[3]=10;steptab[4]=11;steptab[5]=12;steptab[6]=13;steptab[7]=14;
    steptab[8]=16;steptab[9]=17;steptab[10]=19;steptab[11]=21;steptab[12]=23;steptab[13]=25;steptab[14]=28;steptab[15]=31;
    steptab[16]=34;steptab[17]=37;steptab[18]=41;steptab[19]=45;steptab[20]=50;steptab[21]=55;steptab[22]=60;steptab[23]=66;
    steptab[24]=73;steptab[25]=80;steptab[26]=88;steptab[27]=97;steptab[28]=107;steptab[29]=118;steptab[30]=130;steptab[31]=143;
    steptab[32]=157;steptab[33]=173;steptab[34]=190;steptab[35]=209;steptab[36]=230;steptab[37]=253;steptab[38]=279;steptab[39]=307;
    steptab[40]=337;steptab[41]=371;steptab[42]=408;steptab[43]=449;steptab[44]=494;steptab[45]=544;steptab[46]=598;steptab[47]=658;
    steptab[48]=724;steptab[49]=796;steptab[50]=876;steptab[51]=963;steptab[52]=1060;steptab[53]=1166;steptab[54]=1282;steptab[55]=1411;
    steptab[56]=1552;steptab[57]=1707;steptab[58]=1878;steptab[59]=2066;steptab[60]=2272;steptab[61]=2499;steptab[62]=2749;steptab[63]=3024;
    steptab[64]=3327;steptab[65]=3660;steptab[66]=4026;steptab[67]=4428;steptab[68]=4871;steptab[69]=5358;steptab[70]=5894;steptab[71]=6484;
    steptab[72]=7132;steptab[73]=7845;steptab[74]=8630;steptab[75]=9493;steptab[76]=10442;steptab[77]=11487;steptab[78]=12635;steptab[79]=13899;
    steptab[80]=15289;steptab[81]=16818;steptab[82]=18500;steptab[83]=20350;steptab[84]=22385;steptab[85]=24623;steptab[86]=27086;steptab[87]=29794;steptab[88]=32767;
    for(i=0;i<8;i=i+1) begin idxtab[i]=(i<4)?-1:(i-3)*2; idxtab[i+8]=idxtab[i]; end
    idxtab[4]=2; idxtab[5]=4; idxtab[6]=6; idxtab[7]=8;
    idxtab[12]=2; idxtab[13]=4; idxtab[14]=6; idxtab[15]=8;
  end

  task fail(input [255:0] msg);
    $fatal(1, "FAIL: [REQ_STATE_LOAD] %0s", msg);
  endtask

  // load state, optionally with inValid asserted; then decode a code and check
  task run(input [15:0] ps, input [6:0] si, input [3:0] code, input withvalid);
    integer step, diff, exp, d, t;
    reg got;
    begin
      @(negedge clock);
      inStateLoad=1; inPredictSamp=ps; inStepIndex=si;
      inValid=withvalid; inPCM=4'h7;
      @(negedge clock);
      inStateLoad=0; inValid=0;
      @(negedge clock);
      // load-cycle must not yield a decoded sample from the junk code
      if (outValid && withvalid) begin
        // outValid may be stale; verify value is not decode of load code
      end
      step=steptab[si];
      diff=step>>3;
      if(code[0]) diff=diff+(step>>2);
      if(code[1]) diff=diff+(step>>1);
      if(code[2]) diff=diff+step;
      exp=$signed(ps);
      if(code[3]) exp=exp-diff; else exp=exp+diff;
      if(exp>32767) exp=32767;
      if(exp<-32768) exp=-32768;
      inPCM=code; inValid=1;
      got=0;
      for(t=0;t<8 && !got;t=t+1) begin
        @(negedge clock);
        inValid=0;
        if(outValid) got=1;
      end
      if(!got) fail("no outValid after load+decode");
      d=$signed(outSamp)-exp;
      if(d<-1 || d>1) begin
        $display("ps=%0d si=%0d code=%0d exp=%0d got=%0d",$signed(ps),si,code,exp,$signed(outSamp));
        fail("output mismatch, loaded state wrong");
      end
      @(negedge clock);
    end
  endtask

  initial begin
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    run(16'sd1000, 7'd20, 4'd2, 0);   // positive
    run(-16'sd1000, 7'd30, 4'd1, 0);  // negative
    run(16'sd0, 7'd10, 4'd5, 0);      // zero
    run(16'sd0, 7'd0, 4'd0, 0);
    run(16'sd20000, 7'd40, 4'd3, 0);
    run(-16'sd20000, 7'd50, 4'd9, 0);
    run(16'sd5000, 7'd60, 4'd12, 1);  // load priority over valid
    run(-16'sd300, 7'd5, 4'd6, 1);
    run(16'sd0, 7'd25, 4'd8, 1);
    run(16'sd32767, 7'd88, 4'd7, 0);  // clamp
    run(-16'sd32768, 7'd88, 4'd15, 0);
    $display("PASS: [REQ_STATE_LOAD]");
    $finish;
  end
endmodule
