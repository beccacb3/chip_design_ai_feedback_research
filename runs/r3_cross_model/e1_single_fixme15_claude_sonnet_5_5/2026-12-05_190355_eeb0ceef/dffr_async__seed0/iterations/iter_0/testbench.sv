module tb;
  reg clk = 0;
  reg rst = 0;
  reg se = 0;
  reg [7:0] din = 0, si = 0;
  wire [7:0] q8, so8;
  wire q1, so1;
  reg [7:0] exp;

  dffr_async #(.SIZE(8)) d8 (.din(din), .clk(clk), .rst(rst), .q(q8), .se(se), .si(si), .so(so8));
  dffr_async #(.SIZE(1)) d1 (.din(din[0]), .clk(clk), .rst(rst), .q(q1), .se(se), .si(si[0]), .so(so1));

  always #5 clk = ~clk;

  task check(input [255:0] what);
    begin
      if (q8 !== exp) $fatal(1, "FAIL: q8 mismatch %0s got %h exp %h", what, q8, exp);
      if (so8 !== exp) $fatal(1, "FAIL: so8 mismatch %0s", what);
      if (q1 !== exp[0]) $fatal(1, "FAIL: q1 mismatch %0s", what);
      if (so1 !== exp[0]) $fatal(1, "FAIL: so1 mismatch %0s", what);
    end
  endtask

  // one clock cycle with given inputs; expected updated by caller
  task cycle(input [7:0] d, input [7:0] s, input e);
    begin
      @(negedge clk);
      din = d; si = s; se = e;
      @(posedge clk);
      #1;
    end
  endtask

  integer i;
  reg [7:0] rd, rs;
  reg re;

  initial begin
    // initial async reset
    @(negedge clk);
    rst = 1;
    #1;
    exp = 0;
    check("initial reset");
    @(negedge clk);
    // clocks while in reset keep zero
    din = 8'hFF; si = 8'hFF; se = 0;
    @(posedge clk); #1; check("clk during reset din");
    se = 1;
    @(negedge clk);
    @(posedge clk); #1; check("clk during reset si");
    @(negedge clk);
    rst = 0; se = 0;
    #1; check("after release no change");

    // normal mode
    cycle(8'hA5, 8'h3C, 0); exp = 8'hA5; check("normal A5");
    cycle(8'h5A, 8'hC3, 0); exp = 8'h5A; check("normal 5A");
    // scan mode
    cycle(8'hA5, 8'h3C, 1); exp = 8'h3C; check("scan 3C");
    cycle(8'h11, 8'hC3, 1); exp = 8'hC3; check("scan C3");
    // back to normal
    cycle(8'h77, 8'h88, 0); exp = 8'h77; check("normal 77");

    // data change between edges doesn't alter q
    @(negedge clk); din = 8'h12; si = 8'h34; se = 0;
    #2; check("no change off-edge");

    // async reset mid-cycle (clock low then high)
    @(negedge clk);
    din = 8'hEE;
    #1 rst = 1; #1; exp = 0; check("async reset clk low");
    @(posedge clk); #1; check("held in reset at clk edge");
    @(negedge clk);
    rst = 0;
    cycle(8'hF0, 8'h0F, 0); exp = 8'hF0; check("load after reset");
    // async reset while clk high
    @(negedge clk);
    @(posedge clk);
    #2 rst = 1; #1; exp = 0; check("async reset clk high");
    #1 rst = 0;
    #1 check("stays zero after release");
    // reset with scan enabled
    cycle(8'h99, 8'h66, 1); exp = 8'h66; check("scan after reset");
    @(negedge clk);
    #1 rst = 1; #1; exp = 0; check("reset during scan");
    @(negedge clk); rst = 0;

    // random
    for (i = 0; i < 300; i = i + 1) begin
      rd = $random; rs = $random; re = $random;
      if (($random & 7) == 0) begin
        @(negedge clk);
        din = rd; si = rs; se = re;
        #1 rst = 1; #1; exp = 0; check("rand reset");
        @(negedge clk); rst = 0;
      end else begin
        cycle(rd, rs, re);
        exp = re ? rs : rd;
        check("rand");
      end
    end

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
