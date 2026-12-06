module tb;
  parameter SIZE = 8;
  reg [SIZE-1:0] in0, in1;
  reg sel;
  wire [SIZE-1:0] dout;
  reg a0, a1, asel;
  wire adout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));
  dp_mux2es #(.SIZE(1)) dut1 (.dout(adout), .in0(a0), .in1(a1), .sel(asel));

  integer i;
  reg [SIZE-1:0] xs;

  task automatic apply(input [SIZE-1:0] x, input [SIZE-1:0] y, input s);
    begin
      in0 = x; in1 = y; sel = s;
      #1;
      if (s === 1'b1) begin
        if (dout !== y) $fatal(1, "FAIL: [REQ_SEL_HIGH] dout=%b exp in1=%b", dout, y);
      end else if (s === 1'b0) begin
        if (dout !== x) $fatal(1, "FAIL: [REQ_SEL_LOW] dout=%b exp in0=%b", dout, x);
      end else begin
        if (x === y) begin
          if (dout !== x) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=%b dout=%b exp=%b", s, dout, x);
        end else begin
          if (dout !== xs) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=%b dout=%b", s, dout);
        end
      end
    end
  endtask

  initial begin
    xs = {SIZE{1'bx}};
    apply(8'hA5, 8'h5A, 1'b1);
    apply(8'hA5, 8'h5A, 1'b0);
    apply(8'h3C, 8'h3C, 1'b1);
    apply(8'h3C, 8'h3C, 1'b0);
    apply(8'h00, 8'hFF, 1'b1);
    apply(8'h00, 8'hFF, 1'b0);
    apply(8'hFF, 8'h00, 1'b1);
    apply(8'hFF, 8'h00, 1'b0);
    for (i = 0; i < 100; i = i + 1) begin
      apply($random, $random, 1'b0);
      apply($random, $random, 1'b1);
    end
    // default cases
    apply(8'h55, 8'h55, 1'bx);
    apply(8'h55, 8'h55, 1'bz);
    apply(8'h00, 8'h00, 1'bx);
    apply(8'hFF, 8'hFF, 1'bz);
    apply(8'h55, 8'hAA, 1'bx);
    apply(8'h55, 8'hAA, 1'bz);
    apply(8'h00, 8'h01, 1'bx);
    apply(8'h80, 8'h00, 1'bz);
    // transition from defined to undefined and back
    apply(8'h12, 8'h34, 1'b0);
    apply(8'h12, 8'h34, 1'bx);
    apply(8'h12, 8'h34, 1'b1);
    // SIZE=1 instance
    a0 = 0; a1 = 1; asel = 0; #1;
    if (adout !== 1'b0) $fatal(1, "FAIL: [REQ_SEL_LOW] size1");
    asel = 1; #1;
    if (adout !== 1'b1) $fatal(1, "FAIL: [REQ_SEL_HIGH] size1");
    asel = 1'bx; #1;
    if (adout !== 1'bx) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] size1");
    a0 = 1; #1;
    if (adout !== 1'b1) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] size1");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
