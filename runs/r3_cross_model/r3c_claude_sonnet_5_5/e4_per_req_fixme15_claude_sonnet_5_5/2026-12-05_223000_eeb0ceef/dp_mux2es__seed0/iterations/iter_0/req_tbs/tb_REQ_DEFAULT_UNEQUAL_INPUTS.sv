module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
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
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] dout not all X, got %b (sel=%b in0=%h in1=%h)", dout, s, a, b);
    end
  endtask

  integer i;
  initial begin
    // sanity: normal operation
    in0 = 8'h12; in1 = 8'h34; sel = 0; #5;
    if (dout !== 8'h12) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=0 sanity");
    sel = 1; #5;
    if (dout !== 8'h34) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=1 sanity");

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
    if (dout !== in0) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] no recovery to in0");
    sel = 1'bx; #5;
    if (dout !== 8'bxxxxxxxx) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] X after recovery");

    // 1-bit instance
    a0 = 0; b0 = 1; s1 = 1'bx; #5;
    if (d1 !== 1'bx) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE=1 sel=x");
    s1 = 1'bz; #5;
    if (d1 !== 1'bx) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE=1 sel=z");
    a0 = 1; b0 = 0; s1 = 1'bx; #5;
    if (d1 !== 1'bx) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE=1 sel=x rev");

    $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
    $finish;
  end
endmodule
