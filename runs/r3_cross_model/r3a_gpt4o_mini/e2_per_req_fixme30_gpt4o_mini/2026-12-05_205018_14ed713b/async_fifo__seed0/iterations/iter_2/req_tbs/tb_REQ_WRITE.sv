module tb_REQ_WRITE;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT signals
  logic wr_clk;
  logic wr_reset_n;
  logic wr_en;
  logic [W-1:0] wr_data;
  logic full;
  logic afull;
  logic rd_clk;
  logic rd_reset_n;
  logic rd_en;
  logic empty;
  logic aempty;
  logic [W-1:0] rd_data;

  // Instantiate the DUT
  async_fifo #(.W(W), .DP(DP)) dut (
    .wr_clk(wr_clk),
    .wr_reset_n(wr_reset_n),
    .wr_en(wr_en),
    .wr_data(wr_data),
    .full(full),
    .afull(afull),
    .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),
    .rd_en(rd_en),
    .empty(empty),
    .aempty(aempty),
    .rd_data(rd_data)
  );

  // Clock generation
  initial begin
    wr_clk = 0;
    forever #5 wr_clk = ~wr_clk; // 10 time units period
  end

  initial begin
    rd_clk = 0;
    forever #7 rd_clk = ~rd_clk; // 14 time units period
  end

  // Test procedure
  initial begin
    // Reset the DUT
    wr_reset_n = 0;
    rd_reset_n = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;
    #10;

    // Test cases
    test_write_zero();
    test_write_nonzero();
    test_write_disabled();
    test_write_last_address();

    $display("PASS: [REQ_WRITE]");
    $finish;
  end

  // Task to write zero
  task test_write_zero();
    wr_en = 1;
    wr_data = 0;
    #10; // Wait for one clock cycle

    if (full) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing zero.");
    end

    // Read back data to check FIFO state
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    if (empty) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing zero.");
    end

    // Check if the data is written correctly
    if (rd_data !== 0) begin
      $fatal(1, "FAIL: [REQ_WRITE] Expected rd_data to be 0 after writing zero.");
    end
    rd_en = 0; // Disable read
  endtask

  // Task to write non-zero data
  task test_write_nonzero();
    wr_en = 1;
    wr_data = 8'hA5; // Non-zero data
    #10; // Wait for one clock cycle

    if (full) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing non-zero data.");
    end

    // Read back data to check FIFO state
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    if (empty) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing non-zero data.");
    end

    // Check if the data is written correctly
    if (rd_data !== 8'hA5) begin
      $fatal(1, "FAIL: [REQ_WRITE] Expected rd_data to be 0xA5 after writing non-zero data.");
    end
    rd_en = 0; // Disable read
  endtask

  // Task to test disabled write
  task test_write_disabled();
    wr_en = 0; // Disable write
    wr_data = 8'hFF; // Attempt to write data
    #10; // Wait for one clock cycle

    if (full) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after disabled write.");
    end

    // Read back data to check FIFO state
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    if (empty) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after disabled write.");
    end

    // Check if the data remains unchanged
    if (rd_data !== 8'hA5) begin
      $fatal(1, "FAIL: [REQ_WRITE] Expected rd_data to remain 0xA5 after disabled write.");
    end
    rd_en = 0; // Disable read
  endtask

  // Task to test writing at the last address
  task test_write_last_address();
    wr_en = 1;
    for (int i = 0; i < DP; i++) begin
      wr_data = i; // Write data
      #10; // Wait for one clock cycle
    end

    if (!full) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing to last address.");
    end

    // Attempt to write again
    wr_data = 8'h2;
    #10; // Wait for one clock cycle

    if (full) begin
      $fatal(1, "FAIL: [REQ_WRITE] FIFO should still be full after attempting to write.");
    end

    // Read to consume data
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    rd_en = 0; // Disable read
  endtask

endmodule
