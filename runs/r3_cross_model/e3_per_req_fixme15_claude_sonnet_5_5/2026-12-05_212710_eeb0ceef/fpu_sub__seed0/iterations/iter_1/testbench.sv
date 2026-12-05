`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task check_zero(input [255:0] tag);
    begin
      if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] outputs not zero (%0s): sign=%b diff_2=%h exp=%h",
               tag, sign, diff_2, exponent_2); end
    end
  endtask

  task drive(input r, input en, input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      rst = r; enable = en; opa = a; opb = b; fpu_op = 3'b001;
    end
  endtask

  integer i;
  reg [63:0] pa [0:3];
  reg [63:0] pb [0:3];

  initial begin
    pa[0] = 64'h4014000000000000; pb[0] = 64'h3FF0000000000000;
    pa[1] = 64'hC024000000000000; pb[1] = 64'h4008000000000000;
    pa[2] = 64'h0000000000000005; pb[2] = 64'h0000000000000003;
    pa[3] = 64'h7FEFFFFFFFFFFFFF; pb[3] = 64'h3CA0000000000001;
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;

    // initial reset
    repeat (3) drive(1, 0, 64'h0, 64'h0);
    @(posedge clk); #1; check_zero("initial reset");

    for (i = 0; i < 4; i = i + 1) begin
      // run normal operation
      repeat (4) drive(0, 1, pa[i], pb[i]);
      @(posedge clk); #1;
      if (^{sign, diff_2, exponent_2} === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] X outputs after operation %0d", i); end

      // reset asserted, enable low
      repeat (3) drive(1, 0, pa[i], pb[i]);
      @(posedge clk); #1; check_zero("reset enable low");

      // recover
      repeat (4) drive(0, 1, pa[i], pb[i]);

      // reset asserted with enable high, operands changing
      repeat (4) begin
        drive(1, 1, pa[i], pb[(i+1)%4]);
        @(posedge clk); #1; check_zero("reset with enable");
      end
      repeat (2) begin
        drive(1, 1, pb[i], pa[i]);
        @(posedge clk); #1; check_zero("reset with enable swapped");
      end
    end

    // hold outputs across a long reset
    repeat (5) begin
      drive(1, 1, 64'hFFFFFFFFFFFFFFFF, 64'h8000000000000001);
      @(posedge clk); #1; check_zero("long reset");
    end

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  reg [10:0] exp_ea, exp_eb;
  reg [51:0] exp_ma, exp_mb;

  task automatic check;
    reg [51:0] ma, mb;
    begin
      ma = dut.mantissa_a;
      mb = dut.mantissa_b;
      if (dut.exponent_a !== exp_ea)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch got %h exp %h", dut.exponent_a, exp_ea); end
      if (dut.exponent_b !== exp_eb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch got %h exp %h", dut.exponent_b, exp_eb); end
      if (ma !== exp_ma)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch got %h exp %h", ma, exp_ma); end
      if (mb !== exp_mb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch got %h exp %h", mb, exp_mb); end
    end
  endtask

  // enabled operation: apply operands, clock, check decomposition
  task automatic apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      enable = 1; rst = 0; opa = a; opb = b;
      @(posedge clk);
      #1;
      exp_ea = a[62:52]; exp_eb = b[62:52];
      exp_ma = a[51:0];  exp_mb = b[51:0];
      check;
    end
  endtask

  integer i;
  reg [63:0] ra, rb;

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);
    @(negedge clk); rst = 0;

    // nonzero operands
    apply(64'h4008_0000_0000_0000, 64'h3FF0_0000_0000_0000);
    apply(64'hC01C_1234_5678_9ABC, 64'h4000_FEDC_BA98_7654);
    apply(64'h7FEF_FFFF_FFFF_FFFF, 64'hFFEF_FFFF_FFFF_FFFF);
    // denormal operands
    apply(64'h0000_0000_0000_0001, 64'h000F_FFFF_FFFF_FFFF);
    apply(64'h8008_0000_0000_0000, 64'h3FF0_0000_0000_0001);
    // zero operands
    apply(64'h0, 64'h3FF0_0000_0000_0000);
    apply(64'h4000_0000_0000_0000, 64'h0);
    apply(64'h0, 64'h0);
    apply(64'h8000_0000_0000_0000, 64'h8000_0000_0000_0000);
    // inf/nan style fields
    apply(64'h7FF0_0000_0000_0000, 64'h7FF8_0000_0000_0001);

    // pipeline disabled: registers must hold
    apply(64'h4012_3456_789A_BCDE, 64'h3FE0_1111_2222_3333);
    @(negedge clk);
    enable = 0; opa = 64'h7FEA_AAAA_AAAA_AAAA; opb = 64'h0005_5555_5555_5555;
    repeat (3) begin
      @(posedge clk); #1;
      check;
    end

    // re-enable captures new values
    apply(64'h7FEA_AAAA_AAAA_AAAA, 64'h0005_5555_5555_5555);

    // random
    for (i = 0; i < 100; i = i + 1) begin
      ra = {$urandom, $urandom};
      rb = {$urandom, $urandom};
      if (i % 10 == 0) ra[62:52] = 0;
      if (i % 7 == 0) rb[51:0] = 0;
      apply(ra, rb);
      if (i % 5 == 0) begin
        @(negedge clk);
        enable = 0; opa = ~ra; opb = ~rb;
        @(posedge clk); #1;
        check;
      end
    end

    $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_COMPARISON =====
module tb_REQ_OPERAND_COMPARISON;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=1;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk=~clk;

  task run(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb,
           input exp_sign, input [255:0] name);
    integer i;
    begin
      @(negedge clk);
      opa = {1'b0, ea, ma};
      opb = {1'b0, eb, mb};
      fpu_op = 3'd1;
      enable = 1;
      for (i=0;i<6;i=i+1) @(negedge clk);
      if (^{sign,diff_2,exponent_2} === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on outputs"); end
      if (sign !== exp_sign)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] sign mismatch %0s", name); end
      if (exponent_2 > ((ea > eb) ? ea : eb))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent too large %0s", name); end
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst = 0;
    run(11'h400, 52'h0,  11'h3FF, 52'hF, 1'b0, "exp_a_greater");
    run(11'h400, 52'h5,  11'h400, 52'h5, 1'b0, "all_equal");
    run(11'h3FE, 52'hF,  11'h400, 52'h1, 1'b1, "exp_a_less");
    run(11'h400, 52'h9,  11'h400, 52'h3, 1'b0, "mant_a_greater");
    run(11'h400, 52'h3,  11'h400, 52'h9, 1'b1, "mant_a_less");
    run(11'h7FE, 52'h0,  11'h001, 52'hFFFFF, 1'b0, "big_exp_a_greater");
    run(11'h001, 52'hFFFFF, 11'h7FE, 52'h0, 1'b1, "big_exp_a_less");
    $display("PASS: [REQ_OPERAND_COMPARISON]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SIGN_DETERMINATION =====
module tb_REQ_SIGN_DETERMINATION;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task automatic run(input [63:0] a, input [63:0] b, input [2:0] op);
    reg agteb;
    reg exp_sign;
    begin
      agteb = (a[62:52] > b[62:52]) ||
              ((a[62:52] == b[62:52]) && (a[51:0] >= b[51:0]));
      exp_sign = agteb ? a[63] : ((!b[63]) ^ (op == 3'b000));
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      repeat (4) @(negedge clk);
      if (sign !== exp_sign)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] a=%h b=%h op=%0d sign=%b exp=%b",
               a, b, op, sign, exp_sign); end
    end
  endtask

  integer i;
  reg [63:0] ra, rb;
  initial begin
    opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    // a > b, positive and negative opa
    run(64'h4010000000000000, 64'h3FF0000000000000, 0);
    run(64'hC010000000000000, 64'h3FF0000000000000, 0);
    run(64'hC010000000000000, 64'hBFF0000000000000, 1);
    run(64'h4010000000000000, 64'hBFF0000000000000, 3);
    // equal magnitude -> a>=b
    run(64'h3FF0000000000000, 64'h3FF0000000000000, 0);
    run(64'hBFF0000000000000, 64'h3FF0000000000000, 0);
    // mantissa-only comparison
    run(64'h3FF8000000000000, 64'h3FF4000000000000, 0);
    run(64'h3FF4000000000000, 64'h3FF8000000000000, 0);
    run(64'h3FF4000000000000, 64'hBFF8000000000000, 0);
    run(64'h3FF4000000000000, 64'h3FF8000000000000, 1);
    run(64'h3FF4000000000000, 64'hBFF8000000000000, 1);
    // a < b, subtraction, b sign positive/negative
    run(64'h3FF0000000000000, 64'h4010000000000000, 0);
    run(64'h3FF0000000000000, 64'hC010000000000000, 0);
    // a < b, other ops
    for (i = 1; i < 8; i = i + 1) begin
      run(64'h3FF0000000000000, 64'h4010000000000000, i[2:0]);
      run(64'hBFF0000000000000, 64'hC010000000000000, i[2:0]);
      run(64'h3FF0000000000000, 64'hC010000000000000, i[2:0]);
    end
    // random
    for (i = 0; i < 200; i = i + 1) begin
      ra = {$random, $random};
      rb = {$random, $random};
      if (i % 3 == 0) rb[62:52] = ra[62:52];
      run(ra, rb, $random);
    end
    $display("PASS: [REQ_SIGN_DETERMINATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task run(input [63:0] a, input [63:0] b, input [255:0] name);
    reg [10:0] ea, eb, es, el;
    reg [51:0] ma, mb, ms;
    reg exp_sd, exp_ld, exp_lnsd, exp_snz;
    begin
      ea = a[62:52]; eb = b[62:52];
      ma = a[51:0];  mb = b[51:0];
      if (ea >= eb) begin el = ea; es = eb; ms = mb; end
      else          begin el = eb; es = ea; ms = ma; end
      exp_sd   = (es == 11'd0);
      exp_ld   = (el == 11'd0);
      exp_lnsd = !exp_ld && exp_sd;
      exp_snz  = (es > 11'd0) || (ms != 52'd0);

      // Reset, then apply operands with enable
      @(negedge clk);
      rst = 1; enable = 0; opa = 64'd0; opb = 64'd0;
      repeat (2) @(negedge clk);
      rst = 0; opa = a; opb = b; enable = 1;
      repeat (6) @(posedge clk);
      #1;
      if (dut.small_is_denorm !== exp_sd)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_denorm got %b exp %b", name, dut.small_is_denorm, exp_sd); end
      if (dut.large_is_denorm !== exp_ld)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s large_is_denorm got %b exp %b", name, dut.large_is_denorm, exp_ld); end
      if (dut.large_norm_small_denorm !== exp_lnsd)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s large_norm_small_denorm got %b exp %b", name, dut.large_norm_small_denorm, exp_lnsd); end
      if (dut.small_is_nonzero !== exp_snz)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_nonzero got %b exp %b", name, dut.small_is_nonzero, exp_snz); end
      if ((^exponent_2 === 1'bx) || (^diff_2 === 1'bx) || (sign === 1'bx))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s outputs contain X", name); end
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);

    // small_operand_zero: large normal, small exactly zero
    run(64'h3FF0000000000000, 64'h0000000000000000, "small_zero_b");
    run(64'h0000000000000000, 64'h3FF0000000000000, "small_zero_a");
    // small_operand_denormal + large_norm_small_denorm, nonzero by mantissa
    run(64'h4000000000000000, 64'h0000000000000001, "lnsd_mant_b");
    run(64'h0008000000000000, 64'h3FF0000000000000, "lnsd_mant_a");
    run(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, "lnsd_boundary");
    // small nonzero by exponent
    run(64'h4000000000000000, 64'h3FF0000000000000, "nonzero_exp");
    run(64'h3FF0000000000000, 64'h4000000000000000, "nonzero_exp_swapped");
    run(64'h7FE0000000000000, 64'h0010000000000000, "nonzero_exp_min_norm");
    // large operand denormal (both denormal)
    run(64'h0000000000000003, 64'h0000000000000001, "large_denorm");
    run(64'h0000000000000001, 64'h000FFFFFFFFFFFFF, "large_denorm_max");
    run(64'h000FFFFFFFFFFFFF, 64'h0000000000000000, "large_denorm_small_zero");

    $display("PASS: [REQ_DENORMAL_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_OPERAND_COMPARISON u_REQ_OPERAND_COMPARISON();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_OPERAND_COMPARISON.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
