module tb_REQ_READ;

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
    // Reset DUT
    wr_reset_n = 0;
    rd_reset_n = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;
    #10;

    // Test legal reads
    wr_en = 1;
    wr_data = 8'hAA; // Write data
    #10; // Wait for write
    wr_data = 8'hBB; // Write next data
    #10; // Wait for write
    wr_en = 0; // Disable write

    // Enable read
    rd_en = 1;
    #10; // Read first data
    if (rd_data !== 8'hAA) begin
      $fatal(1, "FAIL: [REQ_READ] Expected rd_data = 0xAA, got rd_data = 0x%0h", rd_data);
    end

    #10; // Read second data
    if (rd_data !== 8'hBB) begin
      $fatal(1, "FAIL: [REQ_READ] Expected rd_data = 0xBB, got rd_data = 0x%0h", rd_data);
    end

    // Check empty condition after reading all data
    rd_en = 0; // Disable read
    #10;
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_READ] Expected FIFO to be empty after reading all data");
    end

    // Check read disabled
    rd_en = 0; // Disable read
    #10;
    if (rd_data !== 8'hBB) begin
      $fatal(1, "FAIL: [REQ_READ] Expected rd_data to remain unchanged when read is disabled");
    end

    // Check read zero
    rd_en = 1; // Enable read
    #10; // Read should still be empty
    if (rd_data !== 8'hBB) begin
      $fatal(1, "FAIL: [REQ_READ] Expected rd_data to be unchanged when reading from empty FIFO");
    end

    // Check read nonzero
    wr_en = 1; // Enable write
    wr_data = 8'hCC; // Write new data
    #10; // Wait for write
    wr_en = 0; // Disable write
    rd_en = 1; // Enable read
    #10; // Read new data
    if (rd_data !== 8'hCC) begin
      $fatal(1, "FAIL: [REQ_READ] Expected rd_data = 0xCC, got rd_data = 0x%0h", rd_data);
    end

    // Check read last address
    rd_en = 0; // Disable read
    #10;
    if (rd_data !== 8'hCC) begin
      $fatal(1, "FAIL: [REQ_READ] Expected rd_data to remain unchanged when read is disabled");
    end

    // Final checks
    $display("PASS: [REQ_READ]");
    $finish;
  end

endmodule
