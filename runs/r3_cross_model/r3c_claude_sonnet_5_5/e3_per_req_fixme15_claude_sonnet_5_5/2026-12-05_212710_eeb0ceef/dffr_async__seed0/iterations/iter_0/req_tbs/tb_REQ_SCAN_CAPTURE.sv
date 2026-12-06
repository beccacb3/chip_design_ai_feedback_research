module tb_REQ_SCAN_CAPTURE;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  integer i;
  reg [SIZE-1:0] exp;

  dffr_async #(.SIZE(SIZE)) dut(.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  initial clk = 0;
  always #5 clk = ~clk;

  task automatic scan(input [SIZE-1:0] s, input [SIZE-1:0] d);
    begin
      @(negedge clk);
      se = 1; si = s; din = d;
      @(posedge clk);
      #1;
      if (q !== s) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q=%h expected si=%h (din=%h)", q, s, d);
      if (so !== q) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so=%h != q=%h", so, q);
      exp = s;
    end
  endtask

  initial begin
    rst = 0; se = 0; din = 0; si = 0;
    #1 rst = 1;
    #2 rst = 0;
    // scan_nonzero then scan_zero
    scan(8'hFF, 8'h00);
    scan(8'h00, 8'hFF);
    scan(8'hA5, 8'h5A);
    scan(8'h00, 8'h00);
    scan(8'h5A, 8'hA5);
    scan(8'h00, 8'h3C);
    for (i = 0; i < SIZE; i = i + 1)
      scan(8'h01 << i, ~(8'h01 << i));
    // distinct inputs random
    for (i = 0; i < 40; i = i + 1)
      scan($random, $random);
    // hold between clock edges: no change without clk edge
    @(negedge clk);
    se = 0; din = 8'h77;
    @(posedge clk); #1;
    if (q !== 8'h77) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] din capture with se=0 failed");
    @(negedge clk);
    se = 1; si = 8'hC3;
    #1;
    if (q !== 8'h77) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q changed without clock edge");
    @(posedge clk); #1;
    if (q !== 8'hC3 || so !== 8'hC3) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] scan after normal mode failed");
    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end
endmodule
