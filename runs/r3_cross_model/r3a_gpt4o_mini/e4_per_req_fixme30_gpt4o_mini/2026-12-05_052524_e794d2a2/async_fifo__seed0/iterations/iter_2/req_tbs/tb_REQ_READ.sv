module tb_REQ_READ;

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

    // Fill the FIFO with data
    wr_en = 1;
    for (int i = 0; i < DP; i++) begin
      wr_data = i;
      #10; // Wait for write clock edge
      if (full) begin
        $fatal(1, "FAIL: [REQ_READ] FIFO should not be full yet.");
      end
    end
    wr_en = 0;

    // Read data from FIFO
    rd_en = 1;
    for (int i = 0; i < DP; i++) begin
      #14; // Wait for read clock edge
      if (empty) begin
        $fatal(1, "FAIL: [REQ_READ] FIFO should not be empty.");
      end
      if (rd_data !== i) begin
        $fatal(1, "FAIL: [REQ_READ] Expected data %0d, got %0d.", i, rd_data);
      end
    end
    rd_en = 0;

    // Check if FIFO is empty after all reads
    #14; // Wait for read clock edge
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after all reads.");
    end

    // Check read disabled
    rd_en = 0;
    #14; // Wait for read clock edge
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_READ] FIFO should still be empty when read is disabled.");
    end

    // Check reading when FIFO is empty
    rd_en = 1;
    #14; // Wait for read clock edge
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_READ] FIFO should be empty, cannot read.");
    end

    // Check reading zero entries
    rd_en = 0;
    #14; // Wait for read clock edge
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_READ] FIFO should be empty when read is disabled.");
    end

    // Check reading last address
    wr_en = 1;
    wr_data = 99; // Arbitrary data
    #10; // Wait for write clock edge
    wr_en = 0;
    rd_en = 1;
    #14; // Wait for read clock edge
    if (rd_data !== 99) begin
      $fatal(1, "FAIL: [REQ_READ] Expected last data 99, got %0d.", rd_data);
    end

    // Final checks
    rd_en = 0;
    #14; // Wait for read clock edge
    if (!empty) begin
      $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after reading last entry.");
    end

    // All tests passed
    $display("PASS: [REQ_READ]");
    $finish;
  end

endmodule
