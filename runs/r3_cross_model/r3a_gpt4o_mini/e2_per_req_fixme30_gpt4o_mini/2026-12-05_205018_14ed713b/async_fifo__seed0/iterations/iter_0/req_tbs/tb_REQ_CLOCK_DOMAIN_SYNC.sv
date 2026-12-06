module tb_REQ_CLOCK_DOMAIN_SYNC;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT signals
  logic wr_clk, wr_reset_n, wr_en;
  logic [W-1:0] wr_data;
  logic rd_clk, rd_reset_n, rd_en;
  logic [W-1:0] rd_data;
  logic full, empty, afull, aempty;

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
    rd_clk = 0;
    forever begin
      #5 wr_clk = ~wr_clk; // 10 time units period
      #5 rd_clk = ~rd_clk; // 10 time units period
    end
  end

  // Reset procedure
  initial begin
    wr_reset_n = 0;
    rd_reset_n = 0;
    #15;
    wr_reset_n = 1;
    rd_reset_n = 1;
  end

  // Test procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;

    // Wait for reset to complete
    @(negedge wr_reset_n);
    @(negedge rd_reset_n);

    // Test synchronization of write pointer
    test_write_pointer_sync();

    // Test synchronization of read pointer
    test_read_pointer_sync();

    // If all tests pass
    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    $finish;
  end

  // Task to test write pointer synchronization
  task test_write_pointer_sync();
    // Write data into FIFO
    wr_en = 1;
    wr_data = 8'hAA; // Example data
    @(posedge wr_clk);
    wr_en = 0;

    // Check if write pointer is synchronized
    if (full) begin
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after one write.");
    end

    // Write more data
    wr_en = 1;
    wr_data = 8'hBB;
    @(posedge wr_clk);
    wr_en = 0;

    // Check if FIFO is still not full
    if (full) begin
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after two writes.");
    end

    // Continue writing until full
    repeat (DP) begin
      wr_en = 1;
      wr_data = $random;
      @(posedge wr_clk);
      wr_en = 0;
    end

    // Check if FIFO is full
    if (!full) begin
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full after writing DP entries.");
    end
  endtask

  // Task to test read pointer synchronization
  task test_read_pointer_sync();
    // Read data from FIFO
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Check if read pointer is synchronized
    if (empty) begin
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty after one read.");
    end

    // Read more data
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Check if FIFO is still not empty
    if (empty) begin
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty after two reads.");
    end

    // Continue reading until empty
    repeat (DP) begin
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;
    end

    // Check if FIFO is empty
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading DP entries.");
    end
  endtask

endmodule
