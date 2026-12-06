`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg             sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b1;
      #1;
      if (dout !== b)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=1 in0=%h in1=%h dout=%h expected %h", a, b, dout, b); end
    end
  endtask

  integer i;
  reg [SIZE-1:0] r0, r1;

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #1;
    // distinct data
    check(8'h00, 8'hFF);
    check(8'hFF, 8'h00);
    check(8'hAA, 8'h55);
    check(8'h55, 8'hAA);
    check(8'h01, 8'h80);
    check(8'h12, 8'h34);
    // same data
    check(8'h00, 8'h00);
    check(8'hFF, 8'hFF);
    check(8'hA5, 8'hA5);
    // in0 changes must not affect dout while sel=1
    in1 = 8'h3C; sel = 1; in0 = 8'h00; #1;
    for (i = 0; i < SIZE; i = i + 1) begin
      in0 = 8'h1 << i; #1;
      if (dout !== 8'h3C)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] dout affected by in0 change, dout=%h", dout); end
    end
    // transition sel 0 -> 1
    in0 = 8'h11; in1 = 8'hEE; sel = 0; #1;
    sel = 1; #1;
    if (dout !== 8'hEE)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] after sel 0->1 dout=%h expected EE", dout); end
    // random
    for (i = 0; i < 200; i = i + 1) begin
      r0 = $urandom; r1 = $urandom;
      if (i % 4 == 0) r1 = r0;
      check(r0, r1);
    end
    $display("PASS: [REQ_SEL_HIGH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg             sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic apply_check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a;
      in1 = b;
      sel = 1'b0;
      #1;
      if (dout !== a)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] sel=0 in0=%h in1=%h dout=%h expected %h", a, b, dout, a); end
      // in1 must not influence output
      in1 = ~b;
      #1;
      if (dout !== a)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] dout changed with in1 while sel=0: dout=%h expected %h", dout, a); end
    end
  endtask

  integer i;
  reg [SIZE-1:0] r;

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #1;
    // distinct data
    apply_check(8'h00, 8'hFF);
    apply_check(8'hFF, 8'h00);
    apply_check(8'hA5, 8'h5A);
    apply_check(8'h5A, 8'hA5);
    apply_check(8'h01, 8'h80);
    apply_check(8'h80, 8'h01);
    // same data
    apply_check(8'h00, 8'h00);
    apply_check(8'hFF, 8'hFF);
    apply_check(8'h3C, 8'h3C);
    // walking ones
    for (i = 0; i < SIZE; i = i + 1) begin
      r = 8'h01 << i;
      apply_check(r, ~r);
      apply_check(r, r);
    end
    // random
    for (i = 0; i < 200; i = i + 1) begin
      r = $urandom;
      apply_check(r, $urandom);
    end
    // same-data explicit with random
    for (i = 0; i < 20; i = i + 1) begin
      r = $urandom;
      in0 = r; in1 = r; sel = 0;
      #1;
      if (dout !== r)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] same data mismatch dout=%h expected %h", dout, r); end
    end
    $display("PASS: [REQ_SEL_LOW]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;
  localparam W = 8;
  reg [W-1:0] in0, in1;
  reg sel;
  wire [W-1:0] dout;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic chk(input [W-1:0] v, input s, input [127:0] name);
    begin
      in0 = v; in1 = v; sel = s;
      #1;
      if (dout !== v)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %0s sel=%b in=%h dout=%h", name, s, v, dout); end
    end
  endtask

  task automatic run(input [W-1:0] v);
    begin
      chk(v, 1'b0, "sel0");
      chk(v, 1'bx, "selx_from0");
      chk(v, 1'b1, "sel1");
      chk(v, 1'bz, "selz_from1");
      chk(v, 1'bx, "selx_from_z");
      chk(v, 1'bz, "selz_from_x");
    end
  endtask

  integer i;
  reg [W-1:0] pats [0:5];
  initial begin
    pats[0] = 8'h00; pats[1] = 8'hFF; pats[2] = 8'hA5;
    pats[3] = 8'h5A; pats[4] = 8'h01; pats[5] = 8'h80;
    for (i = 0; i < 6; i = i + 1) run(pats[i]);
    for (i = 0; i < 20; i = i + 1) run($random);
    // Change data while sel stays X/Z; output must follow
    sel = 1'bx; in0 = 8'h12; in1 = 8'h12; #1;
    if (dout !== 8'h12) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] x hold 1"); end
    in0 = 8'h34; in1 = 8'h34; #1;
    if (dout !== 8'h34) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] x follow"); end
    sel = 1'bz; in0 = 8'h77; in1 = 8'h77; #1;
    if (dout !== 8'h77) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] z follow"); end
    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEFAULT_UNEQUAL_INPUTS =====
module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    reg __req_done = 1'b0;
  reg [7:0] in0, in1;
  reg sel;
  wire [7:0] dout;
  reg a0, b0, s1;
  wire d1;

  dp_mux2es #(.SIZE(8)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));
  dp_mux2es #(.SIZE(1)) dut1 (.dout(d1), .in0(a0), .in1(b0), .sel(s1));

  task automatic chk(input [7:0] a, input [7:0] b, input s, input [255:0] name);
    begin
      in0 = a; in1 = b; sel = s;
      #5;
      if (dout !== 8'bxxxxxxxx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] dout not all X, got %b (sel=%b in0=%h in1=%h)", dout, s, a, b); end
    end
  endtask

  integer i;
  initial begin
    // sanity: normal operation
    in0 = 8'h12; in1 = 8'h34; sel = 0; #5;
    if (dout !== 8'h12) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=0 sanity"); end
    sel = 1; #5;
    if (dout !== 8'h34) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=1 sanity"); end

    // X select
    chk(8'h00, 8'hFF, 1'bx, "x1");
    chk(8'hA5, 8'h5A, 1'bx, "x2");
    chk(8'h00, 8'h01, 1'bx, "x3");
    chk(8'hF0, 8'hF1, 1'bx, "x4");
    // Z select
    chk(8'h00, 8'hFF, 1'bz, "z1");
    chk(8'hA5, 8'h5A, 1'bz, "z2");
    chk(8'h80, 8'h00, 1'bz, "z3");
    chk(8'h3C, 8'h3D, 1'bz, "z4");
    // loop of differing pairs
    for (i = 0; i < 32; i = i + 1) begin
      chk(i[7:0], ~i[7:0], 1'bx, "lx");
      chk(i[7:0], i[7:0] ^ 8'h10, 1'bz, "lz");
    end
    // return to defined sel after X recovers
    sel = 0; #5;
    if (dout !== in0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] no recovery to in0"); end
    sel = 1'bx; #5;
    if (dout !== 8'bxxxxxxxx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] X after recovery"); end

    // 1-bit instance
    a0 = 0; b0 = 1; s1 = 1'bx; #5;
    if (d1 !== 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE=1 sel=x"); end
    s1 = 1'bz; #5;
    if (d1 !== 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE=1 sel=z"); end
    a0 = 1; b0 = 0; s1 = 1'bx; #5;
    if (d1 !== 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE=1 sel=x rev"); end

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
