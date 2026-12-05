module tb_REQ_DENORMAL_DETECTION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op=3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Reference model
  reg [10:0] ex_exp;
  reg [55:0] ex_diff;
  task model(input [63:0] a, input [63:0] b);
    reg [10:0] ea, eb, el, es, ed, exp1;
    reg [51:0] ma, mb;
    reg agt;
    reg [52:0] ml, ms;
    reg ldn, sdn, lnsd;
    reg [55:0] mn, sub, sh, d;
    reg [5:0] cnt;
    integer i;
    reg done;
    begin
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agt = (ea>eb) || (ea==eb && ma>=mb);
      if (agt) begin el=ea; es=eb; ml={(ea!=0),ma}; ms={(eb!=0),mb}; end
      else begin el=eb; es=ea; ml={(eb!=0),mb}; ms={(ea!=0),ma}; end
      ldn=(el==0); sdn=(es==0);
      lnsd=!ldn && sdn;
      ed = el-es;
      if (lnsd) ed = ed-1;
      mn = {1'b0,ml,2'b00};
      sh = {1'b0,ms,2'b00};
      sh = (ed>=56) ? 56'd0 : (sh >> ed);
      d = mn - sh;
      // normalize
      cnt=0; done=0;
      for (i=55;i>=0;i=i-1)
        if (!done) begin
          if (d[i]) done=1; else cnt=cnt+1;
        end
      ex_diff = d;
      ex_exp = el;
      if (d!=0) begin
        if (cnt > el) begin ex_diff = d << (el); ex_exp = 0; end
        else begin ex_diff = d << cnt; ex_exp = el - cnt; end
        if (cnt > el) ex_exp = 0;
      end
    end
  endtask

  task run(input [63:0] a, input [63:0] b, input [255:0] name);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(3) @(negedge clk);
      model(a,b);
      if (exponent_2 !== ex_exp)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s exponent got %h exp %h",name,exponent_2,ex_exp);
      if (diff_2 !== ex_diff)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s diff got %h exp %h",name,diff_2,ex_diff);
    end
  endtask

  initial begin
    opa=0; opb=0;
    repeat(2) @(negedge clk);
    rst=0;
    // small denormal, large normal (large_norm_small_denorm)
    run({1'b0,11'h005,52'h0}, {1'b0,11'h000,52'h4000000000000}, "lnsd_a");
    run({1'b0,11'h001,52'h123}, {1'b0,11'h000,52'hFFFFFFFFFFFFF}, "lnsd_b");
    run({1'b0,11'h010,52'h0}, {1'b0,11'h000,52'h1}, "lnsd_c");
    // swapped order
    run({1'b0,11'h000,52'h4000000000000}, {1'b0,11'h005,52'h0}, "lnsd_swap");
    // both denormal (large denormal)
    run({1'b0,11'h000,52'h8000000000000}, {1'b0,11'h000,52'h2000000000000}, "both_den");
    run({1'b0,11'h000,52'h1000}, {1'b0,11'h000,52'h10}, "both_den2");
    // small nonzero by exponent
    run({1'b0,11'h400,52'h5}, {1'b0,11'h3F0,52'h0}, "nz_exp");
    run({1'b0,11'h002,52'h0}, {1'b0,11'h001,52'h0}, "nz_exp2");
    // small nonzero by mantissa (exp 0)
    run({1'b0,11'h002,52'h0}, {1'b0,11'h000,52'h1}, "nz_man");
    run({1'b0,11'h001,52'h0}, {1'b0,11'h000,52'h8000000000000}, "nz_man2");
    // small zero
    run({1'b0,11'h3FF,52'h0}, {1'b0,11'h000,52'h0}, "zero_small");
    run({1'b0,11'h001,52'hABC}, {1'b0,11'h000,52'h0}, "zero_small2");
    run({1'b0,11'h7FE,52'hFFF}, {1'b0,11'h000,52'h0}, "zero_small3");
    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end
endmodule
