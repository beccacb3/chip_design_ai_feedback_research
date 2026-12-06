module tb_fifo4;

  // Parameters
  parameter dw = 8;
  parameter FIFO_DEPTH = 4;

  // DUT Signals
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

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    clr = 0;
    din = 0;
    we = 0;
    re = 0;

    // Reset the DUT
    #10 rst = 0; // Deassert reset
    #10 rst = 1; // Assert reset again

    // Check initial state after reset
    if (!empty) $fatal(1, "FAIL: FIFO should be empty after reset");
    if (full) $fatal(1, "FAIL: FIFO should not be full after reset");

    // Test writing to FIFO
    for (int i = 0; i < FIFO_DEPTH; i++) begin
      din = i;
      we = 1; // Enable write
      #10; // Wait for clock edge
      we = 0; // Disable write
      #10; // Wait for next clock edge

      // Check FIFO state
      if (empty) $fatal(1, "FAIL: FIFO should not be empty after writing");
      if (full && (i < FIFO_DEPTH - 1)) $fatal(1, "FAIL: FIFO should not be full before reaching depth");

      // Sample output after write operation
      #10; // Wait for next clock edge to allow output to settle
      if (dout !== i) $fatal(1, "FAIL: Output data mismatch, expected %0d, got %0d", i, dout);
    end

    // Check full condition after the last write
    #10; // Wait for clock edge to update full state
    if (!full) $fatal(1, "FAIL: FIFO should be full after writing 4 elements");

    // Test reading from FIFO
    for (int i = 0; i < FIFO_DEPTH; i++) begin
      re = 1; // Enable read
      #10; // Wait for clock edge
      re = 0; // Disable read
      #10; // Wait for next clock edge

      // Sample output after read operation
      #10; // Wait for next clock edge to allow output to settle
      if (full) $fatal(1, "FAIL: FIFO should not be full after reading");
      if (empty && (i < FIFO_DEPTH - 1)) $fatal(1, "FAIL: FIFO should not be empty before reading all elements");
      if (dout !== i) $fatal(1, "FAIL: Output data mismatch, expected %0d, got %0d", i, dout);
    end

    // Check empty condition after the last read
    #10; // Wait for clock edge to update empty state
    if (!empty) $fatal(1, "FAIL: FIFO should be empty after reading all elements");

    // Test clear functionality
    din = 0;
    we = 1; // Enable write
    #10; // Wait for clock edge
    we = 0; // Disable write
    #10; // Wait for next clock edge

    din = 1;
    we = 1; // Enable write
    #10; // Wait for clock edge
    we = 0; // Disable write
    #10; // Wait for next clock edge

    // Clear FIFO
    clr = 1; // Assert clear
    #10; // Wait for clock edge
    clr = 0; // Deassert clear
    #10; // Wait for next clock edge

    // Check state after clear
    if (!empty) $fatal(1, "FAIL: FIFO should be empty after clear");
    if (full) $fatal(1, "FAIL: FIFO should not be full after clear");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
