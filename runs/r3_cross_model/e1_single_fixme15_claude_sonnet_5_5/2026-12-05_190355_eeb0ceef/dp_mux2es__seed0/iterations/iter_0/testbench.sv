module tb;
  reg [7:0] a, b;
  reg s;
  wire [7:0] y;
  reg a1, b1;
  wire y1;
  integer i, j;

  dp_mux2es #(.SIZE(8)) d8 (.dout(y), .in0(a), .in1(b), .sel(s));
  dp_mux2es #(.SIZE(1)) d1 (.dout(y1), .in0(a1), .in1(b1), .sel(s));

  task automatic chk(input [7:0] va, input [7:0] vb, input vs);
    begin
      a = va; b = vb; s = vs; a1 = va[0]; b1 = vb[0];
      #1;
      if (y !== (vs ? vb : va)) $fatal(1, "FAIL: 8-bit mux mismatch sel=%b a=%h b=%h y=%h", vs, va, vb, y);
      if (y1 !== (vs ? vb[0] : va[0])) $fatal(1, "FAIL: 1-bit mux mismatch");
    end
  endtask

  initial begin
    chk(8'h00, 8'hFF, 0);
    chk(8'h00, 8'hFF, 1);
    chk(8'hFF, 8'h00, 0);
    chk(8'hFF, 8'h00, 1);
    chk(8'h55, 8'hAA, 0);
    chk(8'h55, 8'hAA, 1);
    // all input combos for 1-bit instance
    for (i = 0; i < 2; i = i + 1)
      for (j = 0; j < 2; j = j + 1) begin
        chk(i, j, 0);
        chk(i, j, 1);
      end
    // random data
    for (i = 0; i < 300; i = i + 1)
      chk($urandom, $urandom, $urandom);
    // dynamic input change while sel is held
    chk(8'h12, 8'h34, 0);
    a = 8'h99; #1;
    if (y !== 8'h99) $fatal(1, "FAIL: no update on in0 change");
    chk(8'h12, 8'h34, 1);
    b = 8'h77; #1;
    if (y !== 8'h77) $fatal(1, "FAIL: no update on in1 change");
    a = 8'h00; #1;
    if (y !== 8'h77) $fatal(1, "FAIL: in0 change leaked while sel=1");
    // unknown select with differing inputs
    a = 8'h55; b = 8'hAA; s = 1'bx; #1;
    if (y !== 8'hxx) $fatal(1, "FAIL: sel=x should give x, y=%h", y);
    s = 1'bz; #1;
    if (y !== 8'hxx) $fatal(1, "FAIL: sel=z should give x, y=%h", y);
    // recovery
    chk(8'h55, 8'hAA, 0);
    chk(8'h55, 8'hAA, 1);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
