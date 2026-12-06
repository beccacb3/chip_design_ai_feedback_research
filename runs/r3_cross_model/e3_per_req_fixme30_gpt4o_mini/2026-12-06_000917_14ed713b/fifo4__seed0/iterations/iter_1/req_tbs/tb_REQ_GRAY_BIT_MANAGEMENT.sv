module tb_REQ_GRAY_BIT_MANAGEMENT;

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
    forever #5 clk = ~clk; // 10 time units period
  end

  // Task to reset the FIFO
  task reset_fifo;
    begin
      rst = 1;
      #10;
      rst = 0;
      #10; // Allow time for reset to take effect
    end
  endtask

  // Task to clear the FIFO
  task clear_fifo;
    begin
      clr = 1;
      #10;
      clr = 0;
      #10; // Allow time for clear to take effect
    end
  endtask

  // Task to write data to FIFO
  task write_fifo(input [dw-1:0] data);
    begin
      din = data;
      we = 1;
      #10;
      we = 0;
      #10; // Allow time for write to take effect
    end
  endtask

  // Task to read data from FIFO
  task read_fifo;
    begin
      re = 1;
      #10;
      re = 0;
      #10; // Allow time for read to take effect
    end
  endtask

  // Check gray bit management
  initial begin
    // Initialize signals
    rst = 0;
    clr = 0;
    we = 0;
    re = 0;
    din = 0;

    // Test gray bit cleared on read
    reset_fifo();
    write_fifo(8'hAA); // Write first data
    write_fifo(8'hBB); // Write second data
    read_fifo(); // Read first data
    #10; // Wait for output to settle
    if (empty !== 0 || full !== 0) begin
      $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read: FIFO should not be empty or full after read.");
    end

    // Test gray bit cleared on reset
    reset_fifo();
    #10; // Wait for output to settle
    if (empty !== 1 || full !== 0) begin
      $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset: FIFO should be empty after reset.");
    end

    // Test gray bit cleared on clear
    write_fifo(8'hCC); // Write data
    write_fifo(8'hDD); // Write data
    clear_fifo();
    #10; // Wait for output to settle
    if (empty !== 1 || full !== 0) begin
      $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear: FIFO should be empty after clear.");
    end

    // If all checks pass
    $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
    $finish;
  end

endmodule
