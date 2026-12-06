module tb_REQ_FULL_FLAGS;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO
  localparam ALMOST_FULL_THRESHOLD = DP - 1; // Define almost full threshold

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
    // Variables to track expected states
    int i;
    int expected_full_count = 0;

    // Fill the FIFO
    for (i = 0; i < DP; i++) begin
      wr_en = 1;
      wr_data = i;
      #10; // Wait for the write clock edge

      // Check full condition
      if (full) begin
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full yet.");
      end

      // Introduce a delay to allow FIFO to process the write
      #10; 

      // Check almost full condition
      if (afull && (expected_full_count < ALMOST_FULL_THRESHOLD)) begin
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full yet.");
      end

      expected_full_count++;
    end

    // Check full condition after filling
    wr_en = 1;
    wr_data = 99; // Arbitrary data
    #10; // Wait for the write clock edge
    if (!full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be full now.");
    end
    if (!afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full now.");
    end

    // Deassert write enable and check flags
    wr_en = 0;
    #10; // Wait for the write clock edge
    if (!full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should still be full after wr_en deasserted.");
    end
    if (!afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should still be almost full after wr_en deasserted.");
    end

    // Read from FIFO to clear full condition
    rd_en = 1;
    #10; // Wait for the read clock edge
    rd_en = 0; // Stop reading
    expected_full_count--;

    // Check flags after reading
    if (full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reading.");
    end
    if (afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full after reading.");
    end

    // Continue reading until empty
    while (!empty) begin
      rd_en = 1;
      #10; // Wait for the read clock edge
      rd_en = 0; // Stop reading
      expected_full_count--;
    end

    // Final checks
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be empty now.");
    end
    if (afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full when empty.");
    end
    if (full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full when empty.");
    end
  endtask

endmodule
