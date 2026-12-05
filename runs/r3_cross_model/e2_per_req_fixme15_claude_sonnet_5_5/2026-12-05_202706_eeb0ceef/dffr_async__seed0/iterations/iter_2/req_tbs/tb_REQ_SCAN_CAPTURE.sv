module tb_REQ_SCAN_CAPTURE;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  reg [SIZE-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SIZE)) dut(.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task chk(input [SIZE-1:0] e);
    begin
      if (q !== e) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q=%h expected %h", q, e);
      if (so !== e) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so=%h expected %h", so, e);
    end
  endtask

  task scan_capture(input [SIZE-1:0] s, input [SIZE-1:0] d);
    begin
      @(negedge clk);
      rst = 0; se = 1; si = s; din = d;
      #1 clk = 1;
      #1 chk(s);
      #3 clk = 0;
      // change inputs while clk low; q must hold
      si = ~s; din = ~d;
      #1 chk(s);
    end
  endtask

  initial begin
    clk = 0; rst = 0; se = 1; si = 0; din = 0;
    #2 rst = 1; #2 chk(0);
    rst = 0;
    // scan_nonzero
    scan_capture(8'hFF, 8'h00);
    scan_capture(8'hA5, 8'h5A);
    scan_capture(8'h5A, 8'hFF);
    // scan_zero with nonzero din after nonzero state
    scan_capture(8'h00, 8'hFF);
    scan_capture(8'h3C, 8'h00);
    scan_capture(8'h00, 8'h81);
    // distinct inputs
    for (i = 0; i < 20; i = i + 1)
      scan_capture((i*37+11) & 8'hFF, (i*91+200) & 8'hFF);
    // async reset then scan capture again
    scan_capture(8'hC3, 8'h3C);
    #1 rst = 1; #1 chk(0);
    // posedge with rst=1 and se=1: stays 0
    si = 8'hFF; din = 8'hFF;
    #1 clk = 1; #1 chk(0); #1 clk = 0;
    rst = 0;
    scan_capture(8'h77, 8'h88);
    scan_capture(8'h00, 8'h88);
    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end
endmodule
