module tb;
  reg  [7:0] a, b;
  reg        s;
  wire [7:0] y;
  reg        a1, b1;
  wire       y1;

  dp_mux2es #(.SIZE(8)) dut  (.dout(y),  .in0(a),  .in1(b),  .sel(s));
  dp_mux2es #(.SIZE(1)) dut1 (.dout(y1), .in0(a1), .in1(b1), .sel(s));

  // Reference model for 8-bit instance
  function [7:0] model8(input [7:0] i0, input [7:0] i1, input sel);
    begin
      if (sel === 1'b1)      model8 = i1;
      else if (sel === 1'b0) model8 = i0;
      else if (i0 === i1)    model8 = i0;
      else                   model8 = 8'bxxxxxxxx;
    end
  endfunction

  // Reference model for 1-bit instance
  function model1(input i0, input i1, input sel);
    begin
      if (sel === 1'b1)      model1 = i1;
      else if (sel === 1'b0) model1 = i0;
      else if (i0 === i1)    model1 = i0;
      else                   model1 = 1'bx;
    end
  endfunction

  // Apply stimulus, wait, compare both instances with their own expected values
  task chk(input [7:0] ia, input [7:0] ib, input rs);
    reg [7:0] e8;
    reg       e1;
    begin
      a = ia; b = ib; s = rs; a1 = ia[0]; b1 = ib[0];
      e8 = model8(ia, ib, rs);
      e1 = model1(ia[0], ib[0], rs);
      #5;
      if (y !== e8) begin
        if (rs === 1'b1)
          $fatal(1, "FAIL: [REQ_SEL_HIGH] SIZE8 a=%h b=%h got %b exp %b", ia, ib, y, e8);
        else if (rs === 1'b0)
          $fatal(1, "FAIL: [REQ_SEL_LOW] SIZE8 a=%h b=%h got %b exp %b", ia, ib, y, e8);
        else if (ia === ib)
          $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] SIZE8 sel=%b a=%h got %b exp %b", rs, ia, y, e8);
        else
          $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE8 sel=%b a=%h b=%h got %b exp %b", rs, ia, ib, y, e8);
      end
      if (y1 !== e1) begin
        if (rs === 1'b1)
          $fatal(1, "FAIL: [REQ_SEL_HIGH] SIZE1 a=%b b=%b got %b exp %b", ia[0], ib[0], y1, e1);
        else if (rs === 1'b0)
          $fatal(1, "FAIL: [REQ_SEL_LOW] SIZE1 a=%b b=%b got %b exp %b", ia[0], ib[0], y1, e1);
        else if (ia[0] === ib[0])
          $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] SIZE1 sel=%b a=%b got %b exp %b", rs, ia[0], y1, e1);
        else
          $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] SIZE1 sel=%b a=%b b=%b got %b exp %b", rs, ia[0], ib[0], y1, e1);
      end
    end
  endtask

  integer i;
  reg [7:0] ra, rb;
  reg [1:0] k;

  initial begin
    // [REQ_SEL_HIGH] / [REQ_SEL_LOW] directed
    chk(8'hA5, 8'h5A, 1'b1);
    chk(8'h33, 8'h33, 1'b1);
    chk(8'hA5, 8'h5A, 1'b0);
    chk(8'h77, 8'h77, 1'b0);
    // [REQ_DEFAULT_EQUAL_INPUTS]
    chk(8'hC3, 8'hC3, 1'bx);
    chk(8'hC3, 8'hC3, 1'bz);
    chk(8'h00, 8'h00, 1'bx);
    chk(8'hFF, 8'hFF, 1'bz);
    // [REQ_DEFAULT_UNEQUAL_INPUTS]
    chk(8'hC3, 8'h3C, 1'bx);
    chk(8'hC3, 8'h3C, 1'bz);
    chk(8'h00, 8'hFF, 1'bx);
    chk(8'h01, 8'h00, 1'bz);  // differ only in bit 0
    chk(8'h12, 8'h34, 1'bx);  // bit0 equal, upper differ
    chk(8'h10, 8'h00, 1'bz);  // differ only in upper bits
    // transitions
    chk(8'h12, 8'h34, 1'b1);
    chk(8'h12, 8'h34, 1'b0);
    chk(8'h12, 8'h34, 1'bx);
    chk(8'h12, 8'h34, 1'b0);
    // single-bit-difference sweep
    for (i = 0; i < 8; i = i + 1) begin
      ra = 8'hA5;
      rb = ra ^ (8'h01 << i);
      chk(ra, rb, 1'bx);
      chk(ra, rb, 1'bz);
      chk(ra, rb, 1'b0);
      chk(ra, rb, 1'b1);
    end
    // random sweep
    for (i = 0; i < 300; i = i + 1) begin
      ra = $random; rb = $random;
      chk(ra, rb, 1'b0);
      chk(ra, rb, 1'b1);
      chk(ra, ra, 1'bx);
      chk(ra, ra, 1'bz);
      chk(ra, rb, 1'bx);
      chk(ra, rb, 1'bz);
    end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
