module tb_REQ_FULL_FLAGS;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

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
    // Initialize signals
    wr_reset_n = 0;
    rd_reset_n = 0;
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;

    // Apply reset
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;

    // Test full and almost-full conditions
    test_full_flags();
    
    // End simulation
    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end

  // Task to test full and almost-full flags
  task test_full_flags();
    integer i;

    // Fill the FIFO to full
    for (i = 0; i < DP; i++) begin
      wr_data = i;
      wr_en = 1;
      #10; // Wait for the write operation to settle
      wr_en = 0;
      #10; // Wait for the next clock edge
    end

    // Check full condition
    #10; // Allow time for FIFO to update
    if (!full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be full after writing %0d items", DP);
    end

    // Check almost full condition
    if (!afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full after writing %0d items", DP);
    end

    // Attempt to write one more item
    wr_data = DP; // New data
    wr_en = 1;
    #10; // Wait for the write operation to settle
    wr_en = 0;
    #10; // Wait for the next clock edge

    // Check that full condition remains asserted
    #10; // Allow time for FIFO to update
    if (!full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should still be full after attempting to write one more item");
    end

    // Read one item to create space
    rd_en = 1;
    #10; // Wait for the read operation to settle
    rd_en = 0;
    #10; // Wait for the next clock edge

    // Check full condition
    if (full) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reading one item");
    end

    // Check almost full condition
    if (afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full after reading one item");
    end

    // Fill the FIFO to almost full
    for (i = 0; i < DP - 1; i++) begin
      wr_data = i;
      wr_en = 1;
      #10; // Wait for the write operation to settle
      wr_en = 0;
      #10; // Wait for the next clock edge
    end

    // Check almost full condition
    #10; // Allow time for FIFO to update
    if (!afull) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full after writing %0d items", DP - 1);
    end

    // Read all items to empty the FIFO
    for (i = 0; i < DP - 1; i++) begin
      rd_en = 1;
      #10; // Wait for the read operation to settle
      rd_en = 0;
      #10; // Wait for the next clock edge
    end

    // Check empty condition
    #10; // Allow time for FIFO to update
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be empty after reading all items");
    end

    // Check almost empty condition
    if (!aempty) begin
      $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost empty after reading all items");
    end
  endtask

endmodule
