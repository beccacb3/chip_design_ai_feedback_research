module tb_REQ_STEP_INDEX_UPDATE;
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
  integer s, c, ns, o1, o2, m, st, e8, d8, dlt, n, errs;
  reg [3:0] c2;
  reg [3:0] c1;

  task init_tab;
    begin
      steptab[0]=7;steptab[1]=8;steptab[2]=9;steptab[3]=10;steptab[4]=11;steptab[5]=12;
      steptab[6]=13;steptab[7]=14;steptab[8]=16;steptab[9]=17;steptab[10]=19;steptab[11]=21;
      steptab[12]=23;steptab[13]=25;steptab[14]=28;steptab[15]=31;steptab[16]=34;steptab[17]=37;
      steptab[18]=41;steptab[19]=45;steptab[20]=50;steptab[21]=55;steptab[22]=60;steptab[23]=66;
      steptab[24]=73;steptab[25]=80;steptab[26]=88;steptab[27]=97;steptab[28]=107;steptab[29]=118;
      steptab[30]=130;steptab[31]=143;steptab[32]=157;steptab[33]=173;steptab[34]=190;steptab[35]=209;
      steptab[36]=230;steptab[37]=253;steptab[38]=279;steptab[39]=307;steptab[40]=337;steptab[41]=371;
      steptab[42]=408;steptab[43]=449;steptab[44]=494;steptab[45]=544;steptab[46]=598;steptab[47]=658;
      steptab[48]=724;steptab[49]=796;steptab[50]=876;steptab[51]=963;steptab[52]=1060;steptab[53]=1166;
      steptab[54]=1282;steptab[55]=1411;steptab[56]=1552;steptab[57]=1707;steptab[58]=1878;steptab[59]=2066;
      steptab[60]=2272;steptab[61]=2499;steptab[62]=2749;steptab[63]=3024;steptab[64]=3327;steptab[65]=3660;
      steptab[66]=4026;steptab[67]=4428;steptab[68]=4871;steptab[69]=5358;steptab[70]=5894;steptab[71]=6484;
      steptab[72]=7132;steptab[73]=7845;steptab[74]=8630;steptab[75]=9493;steptab[76]=10442;steptab[77]=11487;
      steptab[78]=12635;steptab[79]=13899;steptab[80]=15289;steptab[81]=16818;steptab[82]=18500;steptab[83]=20350;
      steptab[84]=22385;steptab[85]=24623;steptab[86]=27086;steptab[87]=29794;steptab[88]=32767;
    end
  endtask

  task load(input integer sidx);
    begin
      @(negedge clock);
      inStateLoad=1; inPredictSamp=16'd0; inStepIndex=sidx[6:0]; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(4) @(negedge clock);
    end
  endtask

  // send one code, return output sample (signed)
  task send(input [3:0] code, output integer o);
    begin
      n=0;
      while(!inReady && n<50) begin @(negedge clock); n=n+1; end
      if(!inReady) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] inReady never asserted");
      inPCM=code; inValid=1;
      @(negedge clock);
      inValid=0;
      n=0;
      while(!outValid && n<30) begin @(negedge clock); n=n+1; end
      if(!outValid) $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] outValid never asserted");
      o=$signed(outSamp);
      repeat(4) @(negedge clock);
    end
  endtask

  initial begin
    init_tab;
    repeat(3) @(negedge clock);
    reset=0;
    @(negedge clock);
    // Every start index (incl. 0 and 88 boundaries) x every code.
    // First code updates index (with clamp); second code probes the new step size.
    for(s=0;s<=88;s=s+1) begin
      for(c=0;c<16;c=c+1) begin
        c1=c[3:0];
        if(c1[2:0]<4) ns=s-1; else ns=s+((c1[2:0]-3)*2);
        if(ns<0) ns=0;
        if(ns>88) ns=88;
        st=steptab[ns];
        load(s);
        send(c1,o1);
        if(st<=10000) m=7; else m=0;
        if(o1>=0) c2={1'b1,m[2:0]}; else c2={1'b0,m[2:0]};
        send(c2,o2);
        dlt=o2-o1;
        d8=dlt*8;
        e8=st*(2*m+1);
        if(o1>=0) e8=-e8;
        if(d8-e8>8 || e8-d8>8)
          $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] start idx %0d code %0d: expected idx %0d (step %0d), delta %0d, expected ~%0d/8",
                 s,c,ns,st,dlt,e8);
      end
    end
    // Sustained underflow: many index-decreasing codes at index 0, then probe
    load(0);
    for(s=0;s<12;s=s+1) send(4'h0,o1);
    send(4'h0,o1); send(4'h7,o2);
    // step after 7 from idx0 -> idx 8 : probe
    send(4'h8,o1); send(4'h0,o2);
    if((o2-o1)*8 - steptab[8] > 8 || steptab[8]-(o2-o1)*8 > 8)
      $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] index after underflow+climb wrong");
    // Sustained overflow: many increasing codes, index must saturate at 88
    load(80);
    for(s=0;s<10;s=s+1) send(4'h7,o1);
    send(4'h8,o1); send(4'h0,o2);
    // after the final 8 (index decrement by 1 from 88 -> 87) step = 29794... probe is 0 -> diff step/8 of idx 87
    send(4'h0,o1); send(4'h8,o2);
    d8=(o2-o1)*8; e8=-steptab[86];
    if(d8-e8>8 || e8-d8>8)
      $fatal(1,"FAIL: [REQ_STEP_INDEX_UPDATE] index not saturated at 88 after sustained increase");
    $display("PASS: [REQ_STEP_INDEX_UPDATE]");
    $finish;
  end
endmodule
