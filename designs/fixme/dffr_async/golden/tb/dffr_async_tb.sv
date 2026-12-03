
`timescale 1ns/1ps

module dffr_async_tb;

  reg clk = 0;
  reg rst = 0;
  reg se = 0;
  reg din = 0;
  reg si = 0;

  wire q;
  wire so;

  dffr_async dut (
    .din(din),
    .clk(clk),
    .rst(rst),
    .q(q),
    .se(se),
    .si(si),
    .so(so)
  );

  task check_output(input expected);
    begin
      #1;
      if (q !== expected || so !== expected) begin
        $display("FAIL: expected=%b q=%b so=%b",
                 expected, q, so);
        $fatal(1, "Output mismatch");
      end
    end
  endtask

  initial begin
    // Test 1: Asynchronous reset (clock low and normal mode)
    rst = 1; se = 0; clk = 0;
    check_output(0);
    // Reset while clock is high and in scan mode
    clk = 1; se = 1; #5;
    check_output(0);
    clk = 0; se = 0;

    // Test 2: Normal data capture (nonzero with distinct si)
    rst = 0; se = 0; din = 1; si = 0;
    #5 clk = 1;
    check_output(1);

    // Test 2b: Normal data capture (zero with distinct si)
    clk = 0; din = 0; si = 1;
    #5 clk = 1;
    check_output(0);

    // Test 3: Scan mode (zero with distinct din)
    clk = 0; se = 1; si = 0; din = 1;
    #5 clk = 1;
    check_output(0);

    // Test 3b: Scan mode (nonzero with distinct din)
    clk = 0; se = 1; si = 1; din = 0;
    #5 clk = 1;
    check_output(1);

    // Test 4: Return to normal mode
    clk = 0; se = 0; din = 1; si = 0;
    #5 clk = 1;
    check_output(1);

    $display("ALL DFFR_ASYNC TESTS PASSED");
    $finish;
  end

endmodule
