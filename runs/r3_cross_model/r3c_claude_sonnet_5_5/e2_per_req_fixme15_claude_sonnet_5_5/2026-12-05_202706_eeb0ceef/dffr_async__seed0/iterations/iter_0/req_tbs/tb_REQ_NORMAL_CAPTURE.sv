module tb_REQ_NORMAL_CAPTURE;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  reg [SIZE-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  always #5 clk = ~clk;

  task chk(input [SIZE-1:0] d, input [SIZE-1:0] s);
    begin
      @(negedge clk);
      din = d; si = s; se = 0; rst = 0;
      exp = d;
      @(posedge clk);
      #1;
      if (q !== exp) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%h expected %h", q, exp);
      if (so !== exp) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so=%h expected %h", so, exp);
      // change din after edge; q must hold
      din = ~d;
      #2;
      if (q !== exp) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q changed between clock edges");
      if (so !== exp) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so changed between clock edges");
    end
  endtask

  initial begin
    clk = 0; rst = 1; se = 0; din = 0; si = 0;
    #12;
    @(negedge clk);
    rst = 0;
    // normal_nonzero
    chk(8'hFF, 8'h00);
    // normal_zero after nonzero
    chk(8'h00, 8'hFF);
    chk(8'hA5, 8'h5A);
    chk(8'h5A, 8'hA5);
    chk(8'h00, 8'h00);
    // walking one
    for (i = 0; i < SIZE; i = i + 1) chk(8'h01 << i, ~(8'h01 << i));
    // normal_distinct_inputs: si differs from din
    chk(8'h3C, 8'hC3);
    chk(8'h81, 8'h7E);
    // random
    for (i = 0; i < 30; i = i + 1) chk($random, $random);
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    $finish;
  end
endmodule
