module tb_REQ_RESET;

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
    rd_clk = 0;
    forever begin
      #5 wr_clk = ~wr_clk; // 10 time units period
      #5 rd_clk = ~rd_clk; // 10 time units period
    end
  end

  // Reset and test sequence
  initial begin
    // Initialize signals
    wr_reset_n = 0;
    rd_reset_n = 0;
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;

    // Apply resets
    #10;
    wr_reset_n = 1; // Release write reset
    #10;
    rd_reset_n = 1; // Release read reset
    #10; // Wait for additional clock cycles for stabilization

    // Check initial conditions after reset
    if (!full) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after reset.");
    if (!empty) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after reset.");
    if (afull) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost full after reset.");
    if (aempty) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost empty after reset.");

    // Test writing to FIFO
    wr_data = 8'hAA; // Sample data
    wr_en = 1; // Enable write
    #10; // Wait for one clock cycle
    wr_en = 0; // Disable write

    // Check FIFO status after write
    if (full) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after one write.");
    if (empty) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should not be empty after one write.");
    if (!aempty) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should be almost empty after one write.");
    if (aempty) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost empty after one write.");

    // Test reading from FIFO
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    rd_en = 0; // Disable read

    // Check FIFO status after read
    if (!empty) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after read.");
    if (full) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after read.");
    if (!aempty) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should be almost empty after read.");
    if (afull) 
      $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost full after read.");

    // Final check
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
