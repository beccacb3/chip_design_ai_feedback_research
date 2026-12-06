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

  task run(input [63:0] a, input [63:0] b, input [127:0] name);
    reg [10:0] ea, eb, es, el;
    reg [51:0] ma, mb, ms;
    reg agt, e_sd, e_ld, e_lnsd, e_nz;
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(6) @(negedge clk);
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agt = (ea>eb) || (ea==eb && ma>=mb);
      if (agt) begin el=ea; es=eb; ms=mb; end
      else begin el=eb; es=ea; ms=ma; end
      e_sd = (es==0);
      e_ld = (el==0);
      e_lnsd = !e_ld && e_sd;
      e_nz = (es>0) || (ms!=0);
      if (dut.exponent_small !== es)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s exponent_small got %h exp %h",name,dut.exponent_small,es);
      if (dut.exponent_large !== el)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s exponent_large got %h exp %h",name,dut.exponent_large,el);
      if (dut.small_is_denorm !== e_sd)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_denorm got %b exp %b",name,dut.small_is_denorm,e_sd);
      if (dut.large_is_denorm !== e_ld)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s large_is_denorm got %b exp %b",name,dut.large_is_denorm,e_ld);
      if (dut.large_norm_small_denorm !== e_lnsd)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s large_norm_small_denorm got %b exp %b",name,dut.large_norm_small_denorm,e_lnsd);
      if (dut.small_is_nonzero !== e_nz)
        $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_nonzero got %b exp %b",name,dut.small_is_nonzero,e_nz);
    end
  endtask

  initial begin
    opa=0; opb=0;
    repeat(2) @(negedge clk);
    rst=0;
    // large normal, small denormal
    run({1'b0,11'h005,52'h0}, {1'b0,11'h000,52'h4000000000000}, "lnsd_a");
    run({1'b0,11'h001,52'h123}, {1'b0,11'h000,52'hFFFFFFFFFFFFF}, "lnsd_b");
    run({1'b0,11'h010,52'h0}, {1'b0,11'h000,52'h1}, "lnsd_c");
    run({1'b0,11'h000,52'h4000000000000}, {1'b0,11'h005,52'h0}, "lnsd_swap");
    // both denormal
    run({1'b0,11'h000,52'h8000000000000}, {1'b0,11'h000,52'h2000000000000}, "both_den");
    run({1'b0,11'h000,52'h1000}, {1'b0,11'h000,52'h10}, "both_den2");
    run({1'b0,11'h000,52'h10}, {1'b0,11'h000,52'h1000}, "both_den3");
    // both denormal and zero
    run(64'h0, 64'h0, "both_zero");
    // small nonzero by exponent
    run({1'b0,11'h400,52'h5}, {1'b0,11'h3F0,52'h0}, "nz_exp");
    run({1'b0,11'h002,52'h0}, {1'b0,11'h001,52'h0}, "nz_exp2");
    run({1'b0,11'h7FE,52'h0}, {1'b0,11'h7FD,52'h0}, "nz_exp3");
    // small nonzero by mantissa (exp 0)
    run({1'b0,11'h002,52'h0}, {1'b0,11'h000,52'h1}, "nz_man");
    run({1'b0,11'h001,52'h0}, {1'b0,11'h000,52'h8000000000000}, "nz_man2");
    // small zero
    run({1'b0,11'h3FF,52'h0}, {1'b0,11'h000,52'h0}, "zero_small");
    run({1'b0,11'h001,52'hABC}, {1'b0,11'h000,52'h0}, "zero_small2");
    run({1'b0,11'h7FE,52'hFFF}, {1'b0,11'h000,52'h0}, "zero_small3");
    run({1'b0,11'h000,52'h0}, {1'b0,11'h001,52'h7}, "zero_small_swap");
    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end
endmodule
