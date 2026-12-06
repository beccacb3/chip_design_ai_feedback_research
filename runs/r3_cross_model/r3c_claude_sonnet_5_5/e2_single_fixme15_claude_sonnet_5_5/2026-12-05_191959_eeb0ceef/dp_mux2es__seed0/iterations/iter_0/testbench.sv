module tb;
  reg [7:0] a, b;
  reg s;
  wire [7:0] y;
  reg a1, b1;
  wire y1;

  dp_mux2es #(.SIZE(8)) dut (.dout(y), .in0(a), .in1(b), .sel(s));
  dp_mux2es #(.SIZE(1)) dut1 (.dout(y1), .in0(a1), .in1(b1), .sel(s));

  task chk(input [7:0] ea, input [7:0] eb, input rs, input [7:0] exp, input [255:0] tag);
    begin
      a = ea; b = eb; s = rs; a1 = ea[0]; b1 = eb[0];
      #5;
      if (y !== exp) begin
        $fatal(1, "FAIL: %0s mismatch got %b exp %b", tag, y, exp);
      end
      if (y1 !== exp[0]) begin
        $fatal(1, "FAIL: %0s SIZE1 mismatch got %b exp %b", tag, y1, exp[0]);
      end
    end
  endtask

  integer i;
  reg [7:0] ra, rb;

  initial begin
    // sel high/low, distinct and same data
    chk(8'hA5, 8'h5A, 1'b1, 8'h5A, "[REQ_SEL_HIGH] distinct");
    chk(8'h33, 8'h33, 1'b1, 8'h33, "[REQ_SEL_HIGH] same");
    chk(8'hA5, 8'h5A, 1'b0, 8'hA5, "[REQ_SEL_LOW] distinct");
    chk(8'h77, 8'h77, 1'b0, 8'h77, "[REQ_SEL_LOW] same");
    // default equal
    chk(8'hC3, 8'hC3, 1'bx, 8'hC3, "[REQ_DEFAULT_EQUAL_INPUTS] x");
    chk(8'hC3, 8'hC3, 1'bz, 8'hC3, "[REQ_DEFAULT_EQUAL_INPUTS] z");
    // default unequal
    chk(8'hC3, 8'h3C, 1'bx, 8'hxx, "[REQ_DEFAULT_UNEQUAL_INPUTS] x");
    chk(8'hC3, 8'h3C, 1'bz, 8'hxx, "[REQ_DEFAULT_UNEQUAL_INPUTS] z");
    chk(8'h00, 8'hFF, 1'bx, 8'hxx, "[REQ_DEFAULT_UNEQUAL_INPUTS] x2");
    // random sweeps
    for (i = 0; i < 200; i = i + 1) begin
      ra = $random; rb = $random;
      chk(ra, rb, 1'b0, ra, "[REQ_SEL_LOW] rand");
      chk(ra, rb, 1'b1, rb, "[REQ_SEL_HIGH] rand");
      chk(ra, ra, 1'bx, ra, "[REQ_DEFAULT_EQUAL_INPUTS] rand");
      if (ra !== rb)
        chk(ra, rb, 1'bz, 8'hxx, "[REQ_DEFAULT_UNEQUAL_INPUTS] rand");
    end
    // transition back from x to defined
    chk(8'h12, 8'h34, 1'bx, 8'hxx, "[REQ_DEFAULT_UNEQUAL_INPUTS] pre");
    chk(8'h12, 8'h34, 1'b1, 8'h34, "[REQ_SEL_HIGH] after x");
    chk(8'h12, 8'h34, 1'b0, 8'h12, "[REQ_SEL_LOW] after high");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
