module tb_REQ_EMPTY_FLAGS;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT signals
  reg wr_clk;
  reg wr_reset_n;
  reg wr_en;
  reg [W-1:0] wr_data;
  reg rd_clk;
  reg rd_reset_n;
  reg rd_en;
  wire full;
  wire empty;
  wire afull;
  wire aempty;
  wire [W-1:0] rd_data;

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

    // Allow time for the DUT to stabilize after reset
    #10;

    // Test empty and almost empty flags
    test_empty_flags();
    
    // End simulation
    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end

  // Task to test empty and almost empty flags
  task test_empty_flags;
    // Check initial empty state
    @(posedge wr_clk);
    if (!empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Initial empty flag should be asserted.");
    if (!aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Initial almost empty flag should be asserted.");

    // Write data to FIFO
    wr_en = 1;
    wr_data = 8'hAA; // Write some data
    @(posedge wr_clk);
    wr_en = 0;

    // Check flags after writing
    @(posedge rd_clk);
    if (empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be deasserted after write.");
    if (!aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after write.");

    // Read data from FIFO
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Check flags after reading
    @(posedge wr_clk);
    if (!empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be asserted after read.");
    if (!aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after read.");

    // Write more data to test almost empty condition
    wr_en = 1;
    wr_data = 8'hBB; // Write more data
    @(posedge wr_clk);
    wr_en = 0;

    // Read data to reach almost empty condition
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Check flags
    @(posedge wr_clk);
    if (empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be deasserted after writing and reading.");
    if (!aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after writing and reading.");

    // Read last data to empty FIFO
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Final check for empty and almost empty flags
    @(posedge wr_clk);
    if (!empty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be asserted after all data is read.");
    if (!aempty) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after all data is read.");
  endtask

endmodule
