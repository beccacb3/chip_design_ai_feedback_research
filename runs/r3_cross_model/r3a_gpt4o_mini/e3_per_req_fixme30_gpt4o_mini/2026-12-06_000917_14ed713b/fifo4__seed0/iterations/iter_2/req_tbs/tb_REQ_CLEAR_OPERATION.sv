module tb_REQ_CLEAR_OPERATION;

  // Parameters
  parameter dw = 8;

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

  // Task to check FIFO state
  task check_fifo_state(input logic expected_full, input logic expected_empty);
    if (full !== expected_full) begin
      $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Expected full = %0b, got full = %0b", expected_full, full);
    end
    if (empty !== expected_empty) begin
      $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Expected empty = %0b, got empty = %0b", expected_empty, empty);
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    clr = 0;
    din = 0;
    we = 0;
    re = 0;

    // Release reset
    #10 rst = 0;

    // Check initial state after reset
    check_fifo_state(1'b0, 1'b1); // FIFO should be empty

    // Test clear operation
    clr = 1; // Assert clear
    #10 clr = 0; // Deassert clear
    @(posedge clk); // Wait for clock edge

    // Check FIFO state after clear
    check_fifo_state(1'b0, 1'b1); // FIFO should still be empty

    // Write data to FIFO
    din = 8'hAA; // Example data
    we = 1; // Enable write
    #10 we = 0; // Disable write
    @(posedge clk); // Wait for clock edge

    // Check FIFO state after write
    check_fifo_state(1'b0, 1'b0); // FIFO should not be empty

    // Clear FIFO while it has data
    clr = 1; // Assert clear
    #10 clr = 0; // Deassert clear
    @(posedge clk); // Wait for clock edge

    // Check FIFO state after clear
    check_fifo_state(1'b0, 1'b1); // FIFO should be empty again

    // Attempt to read from empty FIFO
    re = 1; // Enable read
    #10 re = 0; // Disable read
    @(posedge clk); // Wait for clock edge

    // Check FIFO state after read attempt
    check_fifo_state(1'b0, 1'b1); // FIFO should still be empty

    // Write data to FIFO again
    din = 8'hBB; // Example data
    we = 1; // Enable write
    #10 we = 0; // Disable write
    @(posedge clk); // Wait for clock edge

    // Check FIFO state after write
    check_fifo_state(1'b0, 1'b0); // FIFO should not be empty

    // Clear FIFO again
    clr = 1; // Assert clear
    #10 clr = 0; // Deassert clear
    @(posedge clk); // Wait for clock edge

    // Final check
    check_fifo_state(1'b0, 1'b1); // FIFO should be empty

    // If all checks pass
    $display("PASS: [REQ_CLEAR_OPERATION]");
    $finish;
  end

endmodule
