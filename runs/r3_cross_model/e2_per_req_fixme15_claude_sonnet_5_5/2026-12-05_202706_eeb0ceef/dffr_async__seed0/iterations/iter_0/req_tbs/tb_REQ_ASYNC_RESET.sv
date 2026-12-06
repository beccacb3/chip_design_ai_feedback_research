module tb_REQ_ASYNC_RESET;
  parameter SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task chk(input [SIZE-1:0] exp, input [255:0] what);
    begin
      if (q !== exp || so !== exp)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s q=%h so=%h exp=%h", what, q, so, exp);
    end
  endtask

  // Load a value via a clock pulse (clk ends low)
  task load(input s, input [SIZE-1:0] d);
    begin
      rst = 0; se = s;
      din = d; si = d;
      #5 clk = 1; #5 clk = 0; #1;
    end
  endtask

  integer i;
  initial begin
    clk = 0; rst = 0; se = 0; din = 0; si = 0;
    #10;
    for (i = 0; i < 4; i = i + 1) begin
      // reset_normal_mode / clock low
      load(0, {SIZE{1'b1}} ^ i);
      se = i[0]; din = 8'hA5; si = 8'h5A;
      rst = 1; #1;
      chk(0, "reset clock low normal/scan");
      #10; chk(0, "reset held clock low");
      rst = 0; #5;
      chk(0, "after release no clk");

      // reset_scan_mode, clock low
      load(1, 8'hC3);
      chk(8'hC3, "scan load");
      se = 1; rst = 1; #1;
      chk(0, "reset scan mode clk low");
      rst = 0; #4;

      // reset with clock high
      load(0, 8'h3C);
      chk(8'h3C, "normal load");
      clk = 1; #2;
      se = i[1]; din = 8'hFF; si = 8'hFF;
      rst = 1; #1;
      chk(0, "reset clock high");
      #3;
      // clock edge while reset asserted must stay 0
      clk = 0; #2; clk = 1; #2;
      chk(0, "clk edge during reset");
      clk = 0; #2;
      rst = 0; #2;
      chk(0, "after release");

      // reset in scan mode with clock high
      load(1, 8'h96);
      chk(8'h96, "scan load2");
      clk = 1; #2;
      se = 1; rst = 1; #1;
      chk(0, "reset scan clock high");
      clk = 0; #2; rst = 0; #2;
      chk(0, "after release 2");

      // normal operation resumes
      load(0, 8'h77);
      chk(8'h77, "resume normal");
    end
    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
endmodule
