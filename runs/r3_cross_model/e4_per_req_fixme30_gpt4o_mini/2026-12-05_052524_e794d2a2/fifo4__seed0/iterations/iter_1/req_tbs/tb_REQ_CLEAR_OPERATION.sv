module tb_REQ_CLEAR_OPERATION;

  // Parameters
  parameter dw = 8;

  // DUT Signals
  logic clk;
  logic rst;
  logic clr;
  logic [dw-1:0] din;
  logic we;
  logic re;
  logic [dw-1:0] dout;
  logic full;
  logic empty;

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

  // Task to reset the FIFO
  task reset_fifo();
    begin
      rst = 1;
      #10;
      rst = 0;
      #10;
    end
  endtask

  // Task to clear the FIFO
  task clear_fifo();
    begin
      clr = 1;
      #10;
      clr = 0;
      #10;
    end
  endtask

  // Task to write data to FIFO
  task write_fifo(logic [dw-1:0] data);
    begin
      we = 1;
      din = data;
      #10;
      we = 0;
      #10;
    end
  endtask

  // Task to read data from FIFO
  task read_fifo();
    begin
      re = 1;
      #10;
      re = 0;
      #10;
    end
  endtask

  // Initial block for testing
  initial begin
    // Initialize signals
    rst = 0;
    clr = 0;
    we = 0;
    re = 0;
    din = 0;

    // Reset the FIFO
    reset_fifo();

    // Check initial state after reset
    if (!empty) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should be empty after reset.");
    if (full) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should not be full after reset.");

    // Write data to FIFO
    write_fifo(8'hAA);
    write_fifo(8'hBB);
    write_fifo(8'hCC);
    write_fifo(8'hDD');

    // Check full state after a delay
    #10; // Allow time for FIFO to process writes
    if (!full) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should be full after 4 writes.");

    // Clear the FIFO
    clear_fifo();

    // Check state after clear
    #10; // Allow time for FIFO to process clear
    if (!empty) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should be empty after clear.");
    if (full) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should not be full after clear.");

    // Attempt to write after clear
    write_fifo(8'hEE);
    #10; // Allow time for FIFO to process write
    if (empty) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should not be empty after writing.");
    if (full) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should not be full after one write.");

    // Clear while writing
    clear_fifo();
    #10; // Allow time for FIFO to process clear
    if (!empty) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should be empty after clear while writing.");
    
    // Attempt to read from empty FIFO
    read_fifo();
    #10; // Allow time for FIFO to process read
    if (!empty) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO should still be empty after read from empty FIFO.");

    // Final check
    $display("PASS: [REQ_CLEAR_OPERATION]");
    $finish;
  end

endmodule
