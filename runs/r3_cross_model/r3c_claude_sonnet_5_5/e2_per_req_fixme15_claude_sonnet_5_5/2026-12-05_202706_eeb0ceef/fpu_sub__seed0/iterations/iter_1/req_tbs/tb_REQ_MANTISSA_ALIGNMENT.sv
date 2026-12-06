module tb_REQ_MANTISSA_ALIGNMENT;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign; wire [55:0] diff_2; wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),.fpu_op(fpu_op),
              .sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  // Reference model built from the alignment rule
  task automatic model(input [63:0] a, input [63:0] b,
                       output reg s, output reg [55:0] d2, output reg [10:0] e2);
    reg [10:0] ea, eb, el, es, ed;
    reg [51:0] ma, mb, ml, ms;
    reg agt, ageb, sd, ld, lnsd;
    reg [55:0] mi, su, ss, df;
    integer sh, i;
    reg found;
    begin
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agt = ea>eb;
      ageb = agt || (ea==eb && ma>=mb);
      s = ageb ? a[63] : !a[63];
      el = agt?ea:eb; es = agt?eb:ea;
      if (ea==eb) begin
        ml = (ma>=mb)?ma:mb; ms=(ma>=mb)?mb:ma;
      end else begin
        ml = agt?ma:mb; ms = agt?mb:ma;
      end
      sd = (es==0); ld=(el==0);
      lnsd = !ld && sd;
      ed = el-es-lnsd;
      mi = {1'b0,!ld, ml, 2'b00};
      su = {1'b0,!sd, ms, 2'b00};
      ss = su >> ed;
      if (ss==0 && (ms!=0 || !sd)) ss = 56'd1;
      df = mi - ss;
      found=0; sh=0;
      for (i=55;i>=0;i=i-1) if(!found) begin
        if (df[i]) found=1; else sh=sh+1;
      end
      if (sh>el) begin e2=0; d2 = df << el; end
      else begin e2 = el-sh; d2 = df << sh; end
    end
  endtask

  task automatic run(input [63:0] a, input [63:0] b, input string name);
    reg s; reg [55:0] d; reg [10:0] e;
    begin
      @(negedge clk); opa=a; opb=b; enable=1;
      repeat(10) @(negedge clk);
      model(a,b,s,d,e);
      if (^{diff_2,exponent_2,sign} === 1'bx)
        $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %s outputs X/Z",name);
      if (diff_2!==d) $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %s diff_2 %h exp %h",name,diff_2,d);
      if (exponent_2!==e) $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %s exponent %h exp %h",name,exponent_2,e);
      if (sign!==s) $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %s sign %b exp %b",name,sign,s);
    end
  endtask

  integer k;
  reg [63:0] ra, rb;
  initial begin
    repeat(4) @(negedge clk); rst=0;
    // both normalized
    run({1'b0,11'd1030,52'h123456789ABCD},{1'b0,11'd1027,52'hFEDCBA987654},"both_norm");
    run({1'b0,11'd1025,52'h8000000000000},{1'b0,11'd1024,52'h4000000000000},"both_norm2");
    run({1'b0,11'd1023,52'h5555555555555},{1'b0,11'd1023,52'h2222222222222},"same_exp");
    // large denormal
    run({1'b0,11'd0,52'h8000000000000},{1'b0,11'd0,52'h2000000000000},"large_denorm");
    // small denormal
    run({1'b0,11'd1,52'h8000000000000},{1'b0,11'd0,52'h4000000000000},"small_denorm");
    run({1'b0,11'd5,52'hABCDE12345678},{1'b0,11'd0,52'hFFFFFFFFFFFFF},"small_denorm2");
    // shift makes subtrahend zero
    run({1'b0,11'd1500,52'h0},{1'b0,11'd100,52'h1},"shift_zero");
    run({1'b0,11'd200,52'h123},{1'b0,11'd10,52'hFFFFFFFFFFFFF},"shift_zero2");
    // shift does not zero subtrahend
    run({1'b0,11'd1030,52'h0},{1'b0,11'd1029,52'hFFFFFFFFFFFFF},"shift_nz");
    run({1'b0,11'd1030,52'h0},{1'b0,11'd1020,52'h7777777777777},"shift_nz2");
    for (k=0;k<30;k=k+1) begin
      ra={$random,$random}; rb={$random,$random};
      ra[62:52]=11'd600+ra[62:52]%11'd100; rb[62:52]=11'd600+rb[62:52]%11'd100;
      ra[63]=0; rb[63]=0;
      if (ra[62:0]==rb[62:0]) rb[0]=~rb[0];
      run(ra,rb,"rand");
    end
    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    $finish;
  end
endmodule
