module tb;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg  sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  function [SIZE-1:0] expv(input [SIZE-1:0] a, input [SIZE-1:0] b, input s);
    if (s === 1'b1) expv = b;
    else if (s === 1'b0) expv = a;
    else if (a === b) expv = a;
    else expv = {SIZE{1'bx}};
  endfunction

  task automatic check(input [SIZE-1:0] a, input [SIZE-1:0] b, input s);
    reg [SIZE-1:0] e;
    begin
      in0 = a; in1 = b; sel = s;
      #1;
      e = expv(a, b, s);
      if (dout !== e) begin
        if (s === 1'b1)
          $fatal(1, "FAIL: [REQ_SEL_HIGH] in0=%b in1=%b dout=%b exp=%b", a, b, dout, e);
        else if (s === 1'b0)
          $fatal(1, "FAIL: [REQ_SEL_LOW] in0=%b in1=%b dout=%b exp=%b", a, b, dout, e);
        else if (a === b)
          $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=%b in=%b dout=%b exp=%b", s, a, dout, e);
        else
          $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=%b in0=%b in1=%b dout=%b exp=%b", s, a, b, dout, e);
      end
    end
  endtask

  integer i, k;
  reg [SIZE-1:0] a, b;
  reg [2:0] sv;
  reg s;

  initial begin
    // directed cases
    check(8'hAA, 8'h55, 1'b0);
    check(8'hAA, 8'h55, 1'b1);
    check(8'h3C, 8'h3C, 1'b0);
    check(8'h3C, 8'h3C, 1'b1);
    check(8'h00, 8'hFF, 1'b0);
    check(8'h00, 8'hFF, 1'b1);
    check(8'h5A, 8'h5A, 1'bx);
    check(8'h5A, 8'h5A, 1'bz);
    check(8'h00, 8'h00, 1'bx);
    check(8'hFF, 8'hFF, 1'bz);
    check(8'hAA, 8'h55, 1'bx);
    check(8'hAA, 8'h55, 1'bz);
    check(8'h00, 8'h01, 1'bx);
    check(8'h80, 8'h00, 1'bz);
    // dynamic changes: sel toggling and input changes
    check(8'h12, 8'h34, 1'b0);
    check(8'h12, 8'h34, 1'bx);
    check(8'h12, 8'h34, 1'b1);
    check(8'h12, 8'h12, 1'bz);
    check(8'h12, 8'h34, 1'b0);
    // single-bit differences
    for (i = 0; i < SIZE; i = i + 1) begin
      a = 8'hA5;
      b = a ^ (8'h01 << i);
      check(a, b, 1'b0);
      check(a, b, 1'b1);
      check(a, b, 1'bx);
      check(a, b, 1'bz);
    end
    // random
    for (k = 0; k < 300; k = k + 1) begin
      a = $random;
      b = ($random % 4 == 0) ? a : $random;
      sv = $unsigned($random) % 4;
      case (sv)
        0: s = 1'b0;
        1: s = 1'b1;
        2: s = 1'bx;
        default: s = 1'bz;
      endcase
      check(a, b, s);
    end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
