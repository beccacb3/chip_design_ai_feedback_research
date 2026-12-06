module tb_REQ_FULL_FLAGS;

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

  // Reset and stimulus generation
  initial begin
    // Reset the FIFO
    wr_reset_n = 0;
    rd_reset_n = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;
    #10;

    // Test full and almost full conditions
    test_full_flags();
    
    // End simulation
    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end

  // Task to test full and almost full flags
  task test_full_flags();
    // Variables to track expected state
    int write_count = 0;
    int max_count = DP; // Maximum count for full condition
    int almost_full_threshold = DP - 1; // Threshold for almost full

    // Write data until full
    for (int i = 0; i < max_count; i++) begin
      wr_en = 1;
      wr_data = i;
      @(posedge wr_clk);
      if (full) begin
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full yet.");
      end
      if (i >= almost_full_threshold && !afull) begin
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full.");
      end
      write_count++;
    end

    // Check full condition
    wr_en = 1;
    wr_data = 99; // Arbitrary data
    @(posedge wr_clk);
    if (!full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be full.");
    end

    // Deassert write enable and check flags
    wr_en = 0;
    @(posedge wr_clk); // Wait for the clock edge after disabling write
    // Allow time for internal state to settle
    @(posedge wr_clk); // Additional clock edge to ensure state update
    if (!full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should remain full after write disable.");
    end
    if (afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full after write disable.");
    end

    // Read data to clear full condition
    rd_en = 1;
    for (int i = 0; i < max_count; i++) begin
      @(posedge rd_clk);
      if (empty) begin
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be empty.");
      end
      if (i == max_count - 1 && !empty) begin
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be empty after reading all data.");
      end
    end

    // Check flags after reading
    @(posedge rd_clk);
    if (full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reading all data.");
    end
    if (!aempty) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost empty after reading all data.");
    end

    // Reset and check flags
    wr_reset_n = 0;
    rd_reset_n = 0;
    @(posedge wr_clk);
    @(posedge rd_clk);
    wr_reset_n = 1;
    rd_reset_n = 1;
    @(posedge wr_clk);
    @(posedge rd_clk);
    if (full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reset.");
    end
    if (empty) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be empty after reset.");
    end
  endtask

endmodule
