module tb_REQ_SCAN_CAPTURE;
  localparam SZ = 8;
  reg [SZ-1:0] din, si;
  reg clk, rst, se;
  wire [SZ-1:0] q, so;
  reg [SZ-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SZ)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  always #5 clk = ~clk;

  task chk(input [SZ-1:0] e);
    begin
      if (q !== e) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q=%h expected %h", q, e);
      if (so !== e) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so=%h expected %h", so, e);
    end
  endtask

  // scan capture: drive at negedge, check after posedge
  task scan(input [SZ-1:0] s, input [SZ-1:0] d);
    begin
      @(negedge clk);
      se = 1; si = s; din = d;
      @(posedge clk);
      #1;
      exp = s;
      chk(exp);
    end
  endtask

  initial begin
    clk = 0; rst = 1; se = 1; si = 0; din = 0;
    #12;
    chk(0);
    @(negedge clk);
    rst = 0;

    // scan_nonzero then scan_zero
    scan(8'hA5, 8'h00);
    scan(8'h00, 8'hFF);
    scan(8'hFF, 8'h00);
    scan(8'h00, 8'h00);
    scan(8'h5A, 8'hA5);
    scan(8'h01, 8'hFE);
    scan(8'h80, 8'h7F);

    // distinct inputs with hold between edges
    scan(8'h3C, 8'hC3);
    @(negedge clk);
    si = 8'h11; din = 8'h22;
    #2 chk(8'h3C);
    se = 0;
    #2 chk(8'h3C);
    se = 1;

    // random phase
    for (i = 0; i < 30; i = i + 1)
      scan($random, $random);

    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end
endmodule
