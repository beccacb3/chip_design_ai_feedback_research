module tb_REQ_WRITE;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT Signals
  reg wr_clk;
  reg wr_reset_n;
  reg wr_en;
  reg [W-1:0] wr_data;
  wire full;
  wire afull;
  reg rd_clk;
  reg rd_reset_n;
  reg rd_en;
  wire empty;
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
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;

    // Test cases
    test_write_zero();
    test_write_nonzero();
    test_write_disabled();
    test_write_last_address();

    $display("PASS: [REQ_WRITE]");
    $finish;
  end

  // Task to test writing zero
  task test_write_zero();
    wr_data = 8'h00; // Write zero
    wr_en = 1;
    #10; // Wait for one clock cycle
    wr_en = 0; // Disable write
    #10; // Wait for one clock cycle to allow FIFO to process

    if (full) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing zero.");
    if (empty) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing zero.");
    
    // Check if the read data matches the written zero
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle to allow read
    if (rd_data !== 8'h00) $fatal(1, "FAIL: [REQ_WRITE] Read data should be zero after writing zero.");
    rd_en = 0; // Disable read
  endtask

  // Task to test writing non-zero data
  task test_write_nonzero();
    wr_data = 8'hAB; // Write non-zero data
    wr_en = 1;
    #10; // Wait for one clock cycle
    wr_en = 0; // Disable write
    #10; // Wait for one clock cycle to allow FIFO to process

    if (full) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing non-zero data.");
    if (empty) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing non-zero data.");
    
    // Check if the read data matches the written non-zero value
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle to allow read
    if (rd_data !== 8'hAB) $fatal(1, "FAIL: [REQ_WRITE] Read data should be AB after writing AB.");
    rd_en = 0; // Disable read
  endtask

  // Task to test writing disabled
  task test_write_disabled();
    wr_data = 8'hCD; // Attempt to write while disabled
    wr_en = 0; // Disable write
    #10; // Wait for one clock cycle to allow FIFO to process

    if (full) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full when write is disabled.");
    if (empty) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty when write is disabled.");
    
    // Ensure that the read data does not match the attempted write
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle to allow read
    if (rd_data === 8'hCD) $fatal(1, "FAIL: [REQ_WRITE] Read data should not be CD after writing disabled.");
    rd_en = 0; // Disable read
  endtask

  // Task to test writing at the last address
  task test_write_last_address();
    integer i;
    wr_en = 1;
    for (i = 0; i < DP; i++) begin
      wr_data = i; // Write data
      #10; // Wait for one clock cycle
    end
    wr_en = 0; // Disable write
    #10; // Wait for one clock cycle to allow FIFO to process

    if (!full) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing DP entries.");
  endtask

endmodule
