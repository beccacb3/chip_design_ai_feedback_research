module tb_REQ_CLOCK_DOMAIN_SYNC;

  // Parameters
  parameter W = 8; // Data width
  parameter DP = 4; // Depth of FIFO

  // DUT signals
  logic wr_clk, wr_reset_n, wr_en;
  logic [W-1:0] wr_data;
  logic full, afull;
  logic rd_clk, rd_reset_n, rd_en;
  logic empty, aempty;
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
    rd_clk = 0;
    forever begin
      #5 wr_clk = ~wr_clk; // 10 time units period
      #5 rd_clk = ~rd_clk; // 10 time units period
    end
  end

  // Reset and stimulus generation
  initial begin
    // Reset the FIFO
    wr_reset_n = 0;
    rd_reset_n = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;
    #10;

    // Test scenarios
    test_sync_pointers();
    test_pointer_aligned();
    
    // End of test
    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    $finish;
  end

  // Task to test synchronization of pointers
  task test_sync_pointers();
    wr_en = 0;
    rd_en = 0;
    wr_data = 8'hAA;

    // Write data to FIFO
    wr_en = 1;
    #10;
    wr_en = 0;
    if (full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after one write");

    // Read data from FIFO
    rd_en = 1;
    #10;
    rd_en = 0;
    if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty after one read");

    // Check read data
    if (rd_data !== wr_data) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch");

    // Simulate additional writes and reads
    repeat(3) begin
      wr_data = $random;
      wr_en = 1;
      #10;
      wr_en = 0;

      // Check empty before reading
      if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before read");
      rd_en = 1;
      #10;
      rd_en = 0;
    end

    // Final checks
    if (!empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after all reads");
  endtask

  // Task to test pointer alignment
  task test_pointer_aligned();
    wr_en = 0;
    rd_en = 0;
    wr_data = 8'hBB;

    // Fill FIFO to almost full
    for (int i = 0; i < DP-1; i++) begin
      wr_en = 1;
      #10;
      wr_en = 0;
      if (full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full yet");
    end

    // Check almost full condition
    if (!afull) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be almost full");

    // Read one item
    if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before read");
    rd_en = 1;
    #10;
    rd_en = 0;

    // Check that FIFO is not almost full anymore
    if (afull) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be almost full after one read");

    // Fill FIFO completely
    wr_en = 1;
    #10;
    wr_en = 0;

    // Check full condition
    if (!full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full after filling");

    // Read all items
    for (int i = 0; i < DP; i++) begin
      if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before read");
      rd_en = 1;
      #10;
      rd_en = 0;
    end

    // Check empty condition
    if (!empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after all reads");
  endtask

endmodule
