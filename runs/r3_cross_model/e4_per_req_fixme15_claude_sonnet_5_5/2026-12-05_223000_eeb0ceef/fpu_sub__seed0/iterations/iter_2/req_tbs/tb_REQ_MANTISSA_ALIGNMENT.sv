module tb_REQ_MANTISSA_ALIGNMENT;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op=3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(clk,rst,enable,opa,opb,fpu_op,sign,diff_2,exponent_2);
  always #5 clk=~clk;

  reg [55:0] e_diff;
  reg [10:0] e_exp;

  // Reference model: implicit bit at bit 54, normalize toward bit 54
  task model(input [63:0] a, input [63:0] b);
    reg [10:0] ea, eb, el, es;
    reg [51:0] ma, mb, mal, mas;
    reg agt;
    reg [55:0] ml, ms, sh, d;
    reg [10:0] ed;
    integer lz, i, done;
    begin
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agt = (ea>eb) || (ea==eb && ma>=mb);
      el = agt?ea:eb; es = agt?eb:ea;
      mal = agt?ma:mb; mas = agt?mb:ma;
      ml = {1'b0,(el!=0),mal,2'b00};
      ms = {1'b0,(es!=0),mas,2'b00};
      if (el!=0 && es==0) ed = el-1; else ed = el-es;
      if (ed>=56) sh = 56'd0; else sh = (ms >> ed);
      if (sh==0 && (es!=0 || mas!=0)) sh = 56'd1;
      d = ml - sh;
      lz=0; done=0;
      for (i=54;i>=0;i=i-1) begin
        if (!done) begin
          if (d[i]==1'b0) lz=lz+1; else done=1;
        end
      end
      if (el==0) begin e_diff = d; e_exp = 0; end
      else if (lz >= el) begin e_diff = d << (el-1); e_exp = 0; end
      else begin e_diff = d << lz; e_exp = el-lz; end
    end
  endtask

  task run(input [63:0] a, input [63:0] b, input [127:0] name);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(12) @(negedge clk);
      model(a,b);
      if (diff_2 !== e_diff)
        $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %0s diff_2 %h exp %h",name,diff_2,e_diff);
      if (exponent_2 !== e_exp)
        $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %0s exponent_2 %h exp %h",name,exponent_2,e_exp);
    end
  endtask

  initial begin
    opa=0; opb=0;
    repeat(4) @(negedge clk);
    rst=0;
    repeat(2) @(negedge clk);
    // both normalized
    run({1'b0,11'h400,52'h8000000000000},{1'b0,11'h3FF,52'h4000000000000},"both_norm");
    run({1'b0,11'h401,52'h0000000000001},{1'b0,11'h400,52'hFFFFFFFFFFFFF},"both_norm2");
    // large denormal (both denormal)
    run({1'b0,11'h000,52'h8000000000000},{1'b0,11'h000,52'h2000000000000},"large_denorm");
    // small denormal, large normal
    run({1'b0,11'h001,52'h8000000000000},{1'b0,11'h000,52'h4000000000000},"small_denorm");
    run({1'b0,11'h002,52'h0000000000000},{1'b0,11'h000,52'h0000000000005},"small_denorm2");
    // shift makes subtrahend zero (fraction enable -> 1)
    run({1'b0,11'h500,52'h0000000000000},{1'b0,11'h100,52'h0000000000123},"shift_zero");
    run({1'b0,11'h7FE,52'h0000000000000},{1'b0,11'h010,52'h8000000000000},"shift_zero2");
    // shift does not zero
    run({1'b0,11'h400,52'h0000000000000},{1'b0,11'h3FE,52'h8000000000000},"shift_nz");
    run({1'b0,11'h410,52'h1234567890ABC},{1'b0,11'h40E,52'hFEDCBA9876543},"shift_nz2");
    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    $finish;
  end
endmodule
