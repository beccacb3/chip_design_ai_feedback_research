`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg             sel;
  wire [SIZE-1:0] dout;
  integer i;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b1;
      #5;
      if (dout !== b)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] in0=%h in1=%h dout=%h expected %h", a, b, dout, b); end
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #5;
    // sel_high_distinct_data
    check(8'h00, 8'hFF);
    check(8'hFF, 8'h00);
    check(8'hAA, 8'h55);
    check(8'h55, 8'hAA);
    check(8'h01, 8'h80);
    for (i = 0; i < 200; i = i + 1) begin
      in0 = $urandom; in1 = $urandom;
      if (in0 == in1) in1 = ~in1;
      check(in0, in1);
    end
    // sel_high_same_data
    check(8'h00, 8'h00);
    check(8'hFF, 8'hFF);
    check(8'hA5, 8'hA5);
    for (i = 0; i < 50; i = i + 1) begin
      in0 = $urandom;
      check(in0, in0);
    end
    // transition low->high
    for (i = 0; i < 50; i = i + 1) begin
      in0 = $urandom; in1 = ~in0; sel = 0; #5;
      if (dout !== in0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=0 precondition dout=%h expected %h", dout, in0); end
      sel = 1; #5;
      if (dout !== in1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] after sel rise dout=%h expected %h", dout, in1); end
    end
    // change inputs while sel stays high
    sel = 1; in0 = 8'h12; in1 = 8'h34; #5;
    in0 = 8'h99; #5;
    if (dout !== 8'h34)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] in0 change affected dout=%h", dout); end
    in1 = 8'h77; #5;
    if (dout !== 8'h77)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] dout did not follow in1, dout=%h", dout); end
    $display("PASS: [REQ_SEL_HIGH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg [SIZE-1:0] in0, in1;
  reg sel;
  wire [SIZE-1:0] dout;
  integer i;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b0;
      #5;
      if (dout !== a)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] sel=0 in0=%h in1=%h dout=%h expected %h", a, b, dout, a); end
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #5;
    // distinct data
    check(8'h00, 8'hFF);
    check(8'hFF, 8'h00);
    check(8'h55, 8'hAA);
    check(8'hAA, 8'h55);
    check(8'h12, 8'h34);
    for (i = 0; i < 200; i = i + 1) begin
      in0 = $urandom;
      in1 = $urandom;
      if (in1 == in0) in1 = ~in0;
      check(in0, in1);
    end
    // same data
    check(8'h00, 8'h00);
    check(8'hFF, 8'hFF);
    check(8'hA5, 8'hA5);
    for (i = 0; i < 50; i = i + 1) begin
      in0 = $urandom;
      check(in0, in0);
    end
    // in1 changes must not affect dout
    in0 = 8'h3C; in1 = 8'h00; sel = 0; #5;
    for (i = 0; i < 20; i = i + 1) begin
      in1 = $urandom; #5;
      if (dout !== 8'h3C)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] dout changed with in1 while sel=0"); end
    end
    // in0 changes must propagate
    for (i = 0; i < 20; i = i + 1) begin
      in0 = $urandom; #5;
      if (dout !== in0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] dout did not follow in0 change"); end
    end
    // sel toggle back to 0
    in0 = 8'h11; in1 = 8'h22; sel = 1; #5;
    sel = 0; #5;
    if (dout !== 8'h11)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] dout wrong after sel 1->0"); end
    $display("PASS: [REQ_SEL_LOW]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg [SIZE-1:0] in0, in1;
  reg sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check(input [SIZE-1:0] exp, input [255:0] name);
    begin
      #5;
      if (dout !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %0s: sel=%b in0=%h in1=%h dout=%h exp=%h",
               name, sel, in0, in1, dout, exp); end
    end
  endtask

  task automatic run_equal(input [SIZE-1:0] v);
    begin
      in0 = v; in1 = v;
      sel = 1'bx; check(v, "sel_x_equal");
      sel = 1'b0; check(v, "sel_0_equal");
      sel = 1'bz; check(v, "sel_z_equal");
      sel = 1'b1; check(v, "sel_1_equal");
      sel = 1'bx; check(v, "sel_x_equal_again");
    end
  endtask

  integer i;
  reg [SIZE-1:0] pats [0:5];

  initial begin
    pats[0] = 8'h00; pats[1] = 8'hFF; pats[2] = 8'hA5;
    pats[3] = 8'h5A; pats[4] = 8'h01; pats[5] = 8'h80;
    in0 = 0; in1 = 0; sel = 0;
    #5;
    for (i = 0; i < 6; i = i + 1) run_equal(pats[i]);
    for (i = 0; i < 40; i = i + 1) run_equal($random);

    // sanity: defined sel with differing inputs
    in0 = 8'h3C; in1 = 8'hC3;
    sel = 0; check(8'h3C, "sel0_diff");
    sel = 1; check(8'hC3, "sel1_diff");

    // transition from defined sel to x with equal inputs
    in0 = 8'h77; in1 = 8'h77; sel = 0; check(8'h77, "pre");
    sel = 1'bx; check(8'h77, "trans_x");
    sel = 1; in0 = 8'h11; in1 = 8'h11; #1;
    sel = 1'bz; check(8'h11, "trans_z");

    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEFAULT_UNEQUAL_INPUTS =====
module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check_x(input [SIZE-1:0] a, input [SIZE-1:0] b, input s, input [255:0] name);
    begin
      in0 = a; in1 = b; sel = s;
      #5;
      if (dout !== {SIZE{1'bx}})
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] dout not all X (%b) for in0=%b in1=%b sel=%b", dout, a, b, s); end
    end
  endtask

  task automatic check_val(input [SIZE-1:0] a, input [SIZE-1:0] b, input s);
    begin
      in0 = a; in1 = b; sel = s;
      #5;
      if (dout !== (s ? b : a))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] normal mux mismatch sel=%b dout=%b", s, dout); end
    end
  endtask

  integer i;
  reg [SIZE-1:0] pa [0:5];
  reg [SIZE-1:0] pb [0:5];

  initial begin
    pa[0] = 8'h00; pb[0] = 8'hFF;
    pa[1] = 8'hA5; pb[1] = 8'h5A;
    pa[2] = 8'h00; pb[2] = 8'h01;
    pa[3] = 8'h80; pb[3] = 8'h00;
    pa[4] = 8'h12; pb[4] = 8'h13;
    pa[5] = 8'hFE; pb[5] = 8'hFF;

    check_val(8'h3C, 8'hC3, 1'b0);
    check_val(8'h3C, 8'hC3, 1'b1);

    for (i = 0; i < 6; i = i + 1) begin
      check_x(pa[i], pb[i], 1'bx, "x");
      check_x(pa[i], pb[i], 1'bz, "z");
      // swapped order
      check_x(pb[i], pa[i], 1'bx, "x");
      check_x(pb[i], pa[i], 1'bz, "z");
      // recovery to normal operation
      check_val(pa[i], pb[i], 1'b0);
      check_val(pa[i], pb[i], 1'b1);
    end

    // transition X -> Z with unequal inputs
    check_x(8'h0F, 8'hF0, 1'bx, "x");
    check_x(8'h0F, 8'hF0, 1'bz, "z");

    $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module dp_mux2es_combined_tb;
    tb_REQ_SEL_HIGH u_REQ_SEL_HIGH();
    tb_REQ_SEL_LOW u_REQ_SEL_LOW();
    tb_REQ_DEFAULT_EQUAL_INPUTS u_REQ_DEFAULT_EQUAL_INPUTS();
    tb_REQ_DEFAULT_UNEQUAL_INPUTS u_REQ_DEFAULT_UNEQUAL_INPUTS();

    initial begin
        wait (u_REQ_SEL_HIGH.__req_done && u_REQ_SEL_LOW.__req_done && u_REQ_DEFAULT_EQUAL_INPUTS.__req_done && u_REQ_DEFAULT_UNEQUAL_INPUTS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
