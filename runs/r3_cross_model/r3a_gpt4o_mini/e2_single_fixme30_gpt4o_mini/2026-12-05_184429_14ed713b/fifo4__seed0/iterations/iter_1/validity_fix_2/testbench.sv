module tb_fifo4;

  parameter dw = 8;
  reg clk;
  reg rst;
  reg clr;
  reg [dw-1:0] din;
  reg we;
  reg re;
  wire [dw-1:0] dout;
  wire full;
  wire empty;

  // Instantiate the DUT
  fifo4 #(.dw(dw)) dut (
    .clk(clk),
    .rst(rst),
    .clr(clr),
    .din(din),
    .we(we),
    .dout(dout),
    .re(re),
    .full(full),
    .empty(empty)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Task to check FIFO state
  task check_fifo_state(input int expected_wp, input int expected_rp, input bit expected_gb);
    if (dut.wp !== expected_wp)
      $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Expected wp=%0d, got wp=%0d", expected_wp, dut.wp);
    if (dut.rp !== expected_rp)
      $fatal(1, "[REQ_READ_OPERATION] FAIL: Expected rp=%0d, got rp=%0d", expected_rp, dut.rp);
    if (dut.gb !== expected_gb)
      $fatal(1, "[REQ_GRAY_BIT_MANAGEMENT] FAIL: Expected gb=%0b, got gb=%0b", expected_gb, dut.gb);
  endtask

  // Task to reset the FIFO
  task reset_fifo();
    rst = 0; #10; // Assert reset
    rst = 1; #10; // Deassert reset
  endtask

  // Task to clear the FIFO
  task clear_fifo();
    clr = 1; #10; // Assert clear
    clr = 0; #10; // Deassert clear
  endtask

  // Task to write data to FIFO
  task write_fifo(input [dw-1:0] data);
    din = data;
    we = 1; #10; // Assert write enable
    we = 0; #10; // Deassert write enable
    #10; // Wait for DUT to process the write
  endtask

  // Task to read data from FIFO
  task read_fifo();
    re = 1; #10; // Assert read enable
    re = 0; #10; // Deassert read enable
    #10; // Wait for DUT to process the read
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    clr = 0;
    we = 0;
    re = 0;
    din = 0;

    // Test reset functionality
    reset_fifo();
    check_fifo_state(0, 0, 0); // Check initial state after reset

    // Test clear functionality
    write_fifo(8'hAA); // Write data
    write_fifo(8'hBB);
    clear_fifo();
    check_fifo_state(0, 0, 0); // Check state after clear

    // Test write operation
    write_fifo(8'h01);
    #10; // Wait for DUT to process the write
    check_fifo_state(1, 0, 0); // wp=1, rp=0, gb=0
    write_fifo(8'h02);
    #10; // Wait for DUT to process the write
    check_fifo_state(2, 0, 0); // wp=2, rp=0, gb=0
    write_fifo(8'h03);
    #10; // Wait for DUT to process the write
    check_fifo_state(3, 0, 0); // wp=3, rp=0, gb=0
    write_fifo(8'h04);
    #10; // Wait for DUT to process the write
    check_fifo_state(0, 0, 1); // wp=0, rp=0, gb=1 (full)

    // Test full flag
    if (!full)
      $fatal(1, "[REQ_FULL_FLAG] FAIL: FIFO should be full");

    // Attempt to write when full
    write_fifo(8'hFF);
    if (full)
      $fatal(1, "[REQ_FULL_FLAG] FAIL: FIFO should still be full");

    // Test read operation
    read_fifo();
    #10; // Wait for DUT to process the read
    check_fifo_state(0, 1, 0); // wp=0, rp=1, gb=0
    read_fifo();
    #10; // Wait for DUT to process the read
    check_fifo_state(0, 2, 0); // wp=0, rp=2, gb=0
    read_fifo();
    #10; // Wait for DUT to process the read
    check_fifo_state(0, 3, 0); // wp=0, rp=3, gb=0
    read_fifo();
    #10; // Wait for DUT to process the read
    check_fifo_state(0, 0, 1); // wp=0, rp=0, gb=1 (empty)

    // Test empty flag
    if (!empty)
      $fatal(1, "[REQ_EMPTY_FLAG] FAIL: FIFO should be empty");

    // Attempt to read when empty
    read_fifo();
    if (!empty)
      $fatal(1, "[REQ_EMPTY_FLAG] FAIL: FIFO should still be empty");

    // Final check
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
