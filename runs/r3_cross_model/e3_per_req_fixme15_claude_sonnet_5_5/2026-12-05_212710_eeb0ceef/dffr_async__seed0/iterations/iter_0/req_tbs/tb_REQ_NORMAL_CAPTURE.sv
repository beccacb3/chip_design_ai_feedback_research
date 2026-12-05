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

  task chk(input [SIZE-1:0] d, input [SIZE-1:0] s);
    begin
      @(negedge clk);
      din = d; si = s; se = 0; rst = 0;
      @(posedge clk);
      exp = d;
      #1;
      if (q !== exp)
        $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%h expected %h", q, exp);
      if (so !== exp)
        $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so=%h expected %h", so, exp);
      // hold check: change din between edges
      @(negedge clk);
      din = ~d;
      #1;
      if (q !== exp)
        $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q changed without clock edge");
    end
  endtask

  initial begin
    din = 0; si = 0; se = 0; rst = 0;
    #2 rst = 1;
    #2 rst = 0;
    @(negedge clk);
    // initial reset to known state
    rst = 1; #1;
    rst = 0;
    // normal_zero
    chk(8'h00, 8'hFF);
    // normal_nonzero
    chk(8'hA5, 8'h00);
    chk(8'hFF, 8'h00);
    chk(8'h00, 8'hFF);
    // normal_distinct_inputs
    chk(8'h5A, 8'hA5);
    chk(8'h3C, 8'hC3);
    for (i = 0; i < 8; i = i + 1)
      chk(8'h01 << i, ~(8'h01 << i));
    for (i = 0; i < 20; i = i + 1)
      chk($random, $random);
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    $finish;
  end
endmodule
