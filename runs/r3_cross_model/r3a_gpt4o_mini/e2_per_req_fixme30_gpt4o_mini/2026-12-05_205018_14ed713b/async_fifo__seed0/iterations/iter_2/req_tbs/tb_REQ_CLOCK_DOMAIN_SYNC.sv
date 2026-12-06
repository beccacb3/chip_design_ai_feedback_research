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
      #10 wr_clk = ~wr_clk; // 20 time units period for write clock
      #15 rd_clk = ~rd_clk; // 30 time units period for read clock
    end
  end

  // Reset procedure
  initial begin
    wr_reset_n = 0;
    rd_reset_n = 0;
    #20; // Hold reset for longer to ensure DUT resets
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
    // Write data into FIFO until full
    for (int i = 0; i < DP; i++) begin
      wr_en = 1;
      wr_data = $random;
      @(posedge wr_clk);
      wr_en = 0;

      // Wait for FIFO state to settle
      #1;

      // Check if FIFO is full
      if (i == DP - 1 && !full) begin
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full after writing DP entries.");
      end else if (full && i < DP - 1) begin
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full before writing DP entries.");
      end
    end
  endtask

  // Task to test read pointer synchronization
  task test_read_pointer_sync();
    // Read data from FIFO until empty
    for (int i = 0; i < DP; i++) begin
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;

      // Wait for FIFO state to settle
      #1;

      // Check if FIFO is empty
      if (i == DP - 1 && !empty) begin
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading DP entries.");
      end else if (empty && i < DP - 1) begin
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before reading DP entries.");
      end
    end
  endtask

endmodule
