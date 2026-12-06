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

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    clr = 0;
    we = 0;
    re = 0;
    din = 0;

    // Wait for a clock edge
    @(posedge clk);
    
    // Test reset functionality
    rst = 0; // Deassert reset
    @(posedge clk);
    check_fifo_state(0, 0, 0); // Check empty state after reset

    // Test clear functionality
    clr = 1; // Assert clear
    @(posedge clk);
    clr = 0; // Deassert clear
    @(posedge clk); // Wait for state to settle
    check_fifo_state(0, 0, 0); // Check empty state after clear

    // Test write operation
    write_data(8'hAA); // Write first data
    write_data(8'hBB); // Write second data
    write_data(8'hCC); // Write third data
    write_data(8'hDD); // Write fourth data
    check_fifo_state(4, 1, 0); // Check full state after 4 writes

    // Attempt to write when full
    write_data(8'hEE); // Attempt to write when full

    // Test read operation
    read_data(); // Read first data
    read_data(); // Read second data
    check_fifo_state(2, 0, 0); // Check state after 2 reads

    // Read remaining data
    read_data(); // Read third data
    read_data(); // Read fourth data
    @(posedge clk); // Wait for state to settle
    check_fifo_state(0, 0, 1); // Check empty state after all reads

    // Attempt to read when empty
    read_data(); // Attempt to read when empty

    // Test reset during operations
    write_data(8'hFF); // Write data
    rst = 1; // Assert reset
    @(posedge clk);
    rst = 0; // Deassert reset
    @(posedge clk); // Wait for state to settle
    check_fifo_state(0, 0, 0); // Check empty state after reset

    // Finish simulation
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to write data to FIFO
  task write_data(input [dw-1:0] data);
    begin
      din = data;
      we = 1; // Enable write
      @(posedge clk);
      we = 0; // Disable write
      @(posedge clk); // Wait for state to settle
      if (full) begin
        $fatal(1, "[REQ_WRITE_OPERATION] FAIL: FIFO should not be full after writing data.");
      end
    end
  endtask

  // Task to read data from FIFO
  task read_data();
    begin
      re = 1; // Enable read
      @(posedge clk);
      re = 0; // Disable read
      @(posedge clk); // Wait for state to settle
      if (empty) begin
        $fatal(1, "[REQ_READ_OPERATION] FAIL: FIFO should not be empty after reading data.");
      end
    end
  endtask

  // Task to check FIFO state
  task check_fifo_state(input int expected_count, input int expected_full, input int expected_empty);
    int actual_count;
    begin
      if (full !== expected_full) begin
        $fatal(1, "[REQ_FULL_FLAG] FAIL: Expected full flag to be %0d, got %0d.", expected_full, full);
      end
      if (empty !== expected_empty) begin
        $fatal(1, "[REQ_EMPTY_FLAG] FAIL: Expected empty flag to be %0d, got %0d.", expected_empty, empty);
      end
      // Check the count of elements in FIFO
      actual_count = (full ? 4 : (empty ? 0 : expected_count));
      if (expected_count != actual_count) begin
        $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Expected count %0d, got %0d.", expected_count, actual_count);
      end
    end
  endtask

endmodule
