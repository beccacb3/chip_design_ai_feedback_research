module tb_REQ_STEP_DELTA_LOOKUP;
  reg clock=0, reset=1;
  reg [3:0] inPCM=0;
  reg inValid=0;
  reg [15:0] inPredictSamp=0;
  reg [6:0] inStepIndex=0;
  reg inStateLoad=0;
  wire inReady, outValid;
  wire [15:0] outSamp;
  ima_adpcm_dec dut(.clock(clock),.reset(reset),.inPCM(inPCM),.inValid(inValid),
    .inReady(inReady),.inPredictSamp(inPredictSamp),.inStepIndex(inStepIndex),
    .inStateLoad(inStateLoad),.outSamp(outSamp),.outValid(outValid));
  always #5 clock=~clock;

  function integer delta(input [2:0] c);
    case (c)
      4: delta=2; 5: delta=4; 6: delta=6; 7: delta=8;
      default: delta=-1;
    endcase
  endfunction

  integer got;

  // Send one code, capture the resulting output
  task send(input [3:0] c);
    integer t, w;
    reg seen;
    begin
      w = 0;
      @(negedge clock);
      while (!(inReady === 1'b1) && w < 50) begin @(negedge clock); w = w + 1; end
      if (inReady !== 1'b1) $fatal(1,"FAIL: [REQ_STEP_DELTA_LOOKUP] inReady never asserted");
      inPCM = c; inValid = 1;
      @(negedge clock);
      inValid = 0;
      seen = 0; t = 0;
      while (!seen && t < 20) begin
        if (outValid === 1'b1) seen = 1;
        else begin @(negedge clock); t = t + 1; end
      end
      if (!seen) $fatal(1,"FAIL: [REQ_STEP_DELTA_LOOKUP] no outValid for code %0d", c);
      if (^outSamp === 1'bx) $fatal(1,"FAIL: [REQ_STEP_DELTA_LOOKUP] outSamp is X");
      got = $signed(outSamp);
      // drain: wait for outValid to drop (bounded)
      t = 0;
      @(negedge clock);
      while (outValid === 1'b1 && t < 10) begin @(negedge clock); t = t + 1; end
      repeat(2) @(negedge clock);
    end
  endtask

  task loadst(input [6:0] idx);
    begin
      @(negedge clock);
      inPredictSamp=16'd0; inStepIndex=idx; inStateLoad=1; inValid=0;
      @(negedge clock);
      inStateLoad=0;
      repeat(3) @(negedge clock);
    end
  endtask

  integer ids [0:11];
  integer k,c,s,i,ni,out1,out2,outB,sum;
  reg [3:0] code;
  initial begin
    ids[0]=40; ids[1]=10; ids[2]=20; ids[3]=60; ids[4]=30; ids[5]=0;
    ids[6]=88; ids[7]=85; ids[8]=1; ids[9]=50; ids[10]=80; ids[11]=70;
    repeat(4) @(negedge clock);
    reset=0;
    repeat(3) @(negedge clock);
    for (k=0;k<12;k=k+1)
      for (c=0;c<8;c=c+1)
        for (s=0;s<2;s=s+1) begin
          i=ids[k];
          code={s[0],c[2:0]};
          ni=i+delta(c[2:0]);
          if (ni<0) ni=0;
          if (ni>88) ni=88;
          // Reference: state at expected new index, probe code 3
          loadst(ni[6:0]);
          send(4'd3);
          outB=got;
          // Actual: start at idx i, send code, then probe code 3
          loadst(i[6:0]);
          send(code);
          out1=got;
          send(4'd3);
          out2=got;
          sum=out1+outB;
          if (sum<=32767 && sum>=-32768) begin
            if (out2!==sum)
              $fatal(1,"FAIL: [REQ_STEP_DELTA_LOOKUP] code %0d idx %0d (exp new idx %0d): probe out %0d exp %0d (out1 %0d, ref %0d)",
                     code,i,ni,out2,sum,out1,outB);
          end
        end
    $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
    $finish;
  end
endmodule
