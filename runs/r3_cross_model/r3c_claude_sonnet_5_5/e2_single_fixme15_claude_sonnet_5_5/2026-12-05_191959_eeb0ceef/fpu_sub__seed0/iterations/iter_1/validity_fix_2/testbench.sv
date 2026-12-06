`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign; wire [55:0] diff_2; wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
    .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  // Model: the implicit bit sits at bit 54, so shift = 54 - msb(diff).
  // A zero diff gives exponent 0 and diff 0.
  task automatic run(input [63:0] a, input [63:0] b, input [2:0] op);
    reg [10:0] ea, eb, el, es, ex, ed;
    reg [51:0] ma, mb, ml, ms;
    reg agb, ld, sd, lnsd, snz, esign, zero;
    reg [55:0] mi, su, ss, df, d1, d1r;
    integer sh, k;
    begin
      @(negedge clk);
      opa=a; opb=b; fpu_op=op; enable=1;
      repeat(10) @(posedge clk);
      #1;
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agb = (ea>eb) || (ea==eb && ma>=mb);
      esign = agb ? a[63] : ((~b[63]) ^ (op==3'b000));
      el = agb?ea:eb; es = agb?eb:ea;
      ml = agb?ma:mb; ms = agb?mb:ma;
      ld=(el==0); sd=(es==0); lnsd=!ld && sd; snz=(es>0)||(ms!=0);
      ed = el-es-lnsd;
      mi={1'b0,!ld,ml,2'b0}; su={1'b0,!sd,ms,2'b0};
      ss = su>>ed;
      if (ss==0 && snz) ss=56'd1;
      df = mi-ss;
      zero = (df==0);
      sh=55;
      for (k=0;k<55;k=k+1) if (df[k]) sh=54-k;
      if (zero) begin ex=0; d1=0; end
      else if (sh>el) begin d1=df<<el; ex=0; end
      else begin d1=df<<sh; ex=el-sh; end
      d1[55]=1'b0;
      d1r = d1>>1;
      if (sign!==esign)
        $fatal(1,"FAIL: [REQ_SIGN_DETERMINATION] sign %b exp %b a=%h b=%h",sign,esign,a,b);
      if (exponent_2!==ex)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent %h exp %h a=%h b=%h",exponent_2,ex,a,b);
      if (zero) begin
        if (diff_2!==56'd0)
          $fatal(1,"FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff expected, got %h a=%h b=%h",diff_2,a,b);
      end else begin
        if (diff_2!==d1 && !(ex==0 && !ld && diff_2===d1r))
          $fatal(1,"FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff %h exp %h a=%h b=%h",diff_2,d1,a,b);
      end
    end
  endtask

  integer i;
  reg [63:0] ra, rb;
  initial begin
    repeat(3) @(posedge clk);
    #1;
    if (sign!==0 || diff_2!==0 || exponent_2!==0) $fatal(1,"FAIL: [REQ_RESET] outputs not cleared");
    @(negedge clk);
    enable=1; opa=64'h4008000000000000; opb=64'h3FF0000000000000;
    repeat(2) @(posedge clk); #1;
    if (sign!==0 || diff_2!==0 || exponent_2!==0) $fatal(1,"FAIL: [REQ_RESET] reset with enable");
    @(negedge clk);
    rst=0;
    run(64'h4008000000000000,64'h3FF0000000000000,0);
    run(64'h3FF0000000000000,64'h4008000000000000,0);
    run(64'h3FF0000000000000,64'h4008000000000000,3'b001);
    run(64'hBFF0000000000000,64'h3FF0000000000000,0);
    run(64'h3FF0000000000000,64'h3FF0000000000000,0);
    run(64'h3FF8000000000000,64'h3FF0000000000000,0);
    run(64'h3FF0000000000000,64'h3FF8000000000000,0);
    run(64'h0000000000000005,64'h0000000000000003,0);
    run(64'h3FF0000000000000,64'h0000000000000001,0);
    run(64'h0000000000000001,64'h3FF0000000000000,0);
    run(64'h4340000000000000,64'h3FF0000000000001,0);
    run(64'h0,64'h0,0);
    run(64'h3FF0000000000000,64'h0,0);
    run(64'h0,64'h3FF0000000000000,0);
    run(64'h0010000000000000,64'h000FFFFFFFFFFFFF,0);
    run(64'h3FF0000000000001,64'h3FF0000000000000,0);
    run(64'h3FF0000000000000,64'h3FEFFFFFFFFFFFFF,0);
    for (i=0;i<300;i=i+1) begin
      ra = {$random,$random};
      rb = {$random,$random};
      if (i%3==1) begin rb = ra; rb[19:0] = $random; end
      if (i%3==2) begin rb = ra; rb[52] = ~ra[52]; end
      run(ra, rb, $random);
    end
    enable=0;
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
