module tb_REQ_EMPTY_FLAG;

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
      #10;
    end
  endtask

  // Task to clear the FIFO
  task clear_fifo;
    begin
      clr = 1;
      #10;
      clr = 0;
      #10;
    end
  endtask

  // Task to write data to the FIFO
  task write_fifo(input [dw-1:0] data);
    begin
      we = 1;
      din = data;
      #10; // Wait for a clock edge
      we = 0;
      #10; // Wait for a clock edge
    end
  endtask

  // Task to read data from the FIFO
  task read_fifo;
    begin
      re = 1;
      #10; // Wait for a clock edge
      re = 0;
      #10; // Wait for a clock edge
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    rst = 0;
    clr = 0;
    we = 0;
    re = 0;
    din = 0;

    // Reset the FIFO
    reset_fifo();

    // Check if FIFO is empty after reset
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reset");
    end

    // Attempt to read from empty FIFO
    read_fifo();
    if (empty !== 1) begin
      $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should still be empty after read attempt");
    end

    // Write data to FIFO
    write_fifo(8'hAA);
    write_fifo(8'hBB);
    write_fifo(8'hCC);
    write_fifo(8'hDD);

    // Check if FIFO is full
    if (!full) begin
      $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be full after 4 writes");
    end

    // Read all data from FIFO
    read_fifo(); // Read 1
    read_fifo(); // Read 2
    read_fifo(); // Read 3
    read_fifo(); // Read 4

    // Allow time for FIFO to update state
    #10;

    // Check if FIFO is empty after all reads
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after all reads");
    end

    // Attempt to read from empty FIFO again
    read_fifo();
    #10; // Allow time for FIFO to update state
    if (empty !== 1) begin
      $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should still be empty after read attempt");
    end

    // Finish the test
    $display("PASS: [REQ_EMPTY_FLAG]");
    $finish;
  end

endmodule
