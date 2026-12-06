module tb_REQ_NORMAL_CAPTURE;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  reg [SIZE-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q),
                                 .se(se), .si(si), .so(so));

  initial clk = 0;
  always #5 clk = ~clk;

  task cap(input [SIZE-1:0] d, input [SIZE-1:0] s);
    begin
      @(negedge clk);
      din = d; si = s; se = 0; rst = 0;
      exp = d;
      @(posedge clk);
      #1;
      if (q !== exp)
        $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%h expected %h (din=%h si=%h)", q, exp, d, s);
      if (so !== exp)
        $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so=%h expected %h", so, exp);
    end
  endtask

  initial begin
    din = 0; si = 0; se = 0; rst = 0;
    #2 rst = 1;
    #2;
    if (q !== 0)
      $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q not zero after reset");
    @(negedge clk);
    rst = 0;
    // nonzero then zero
    cap(8'hA5, 8'h5A);
    cap(8'h00, 8'hFF);
    // nonzero patterns
    cap(8'hFF, 8'h00);
    cap(8'h01, 8'hFE);
    cap(8'h80, 8'h7F);
    cap(8'h5A, 8'hA5);
    cap(8'h00, 8'h00);
    cap(8'h3C, 8'hC3);
    // distinct inputs, si complement
    for (i = 0; i < 40; i = i + 1) begin
      cap($random, $random);
    end
    // hold check: din change between edges must not alter q
    @(negedge clk);
    din = 8'h11; si = 8'h22; se = 0;
    @(posedge clk); #1;
    if (q !== 8'h11)
      $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] capture 0x11 failed");
    @(negedge clk);
    din = 8'hEE;
    #2;
    if (q !== 8'h11)
      $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q changed without clock edge");
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    $finish;
  end
endmodule
