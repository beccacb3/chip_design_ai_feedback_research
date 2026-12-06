`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT signals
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
    #10; // Additional delay for stabilization

    // Check initial conditions after reset
    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after reset"); end
    end
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after reset"); end
    end
    if (afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost full after reset"); end
    end
    if (aempty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost empty after reset"); end
    end

    // Test writing after reset
    wr_data = 8'hAA; // Sample data
    wr_en = 1; // Enable write
    #10; // Wait for one clock cycle
    wr_en = 0; // Disable write
    #10; // Wait for status to settle

    // Check FIFO status after write
    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after one write"); end
    end
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be empty after one write"); end
    end

    // Test reading after writing
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    rd_en = 0; // Disable read
    #10; // Wait for status to settle

    // Check FIFO status after read
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after read"); end
    end

    // Final checks
    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after read"); end
    end
    if (afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost full after read"); end
    end
    if (!aempty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be almost empty after read"); end
    end

    // End of tests
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_WRITE =====
module tb_REQ_WRITE;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test writing zero
  task test_write_zero();
    wr_data = 8'h00; // Write zero
    wr_en = 1;
    #10; // Wait for one clock cycle
    wr_en = 0; // Disable write
    #10; // Wait for one clock cycle to allow FIFO to process

    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing zero."); end
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing zero."); end
    
    // Check if the read data matches the written zero
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle to allow read
    if (rd_data !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read data should be zero after writing zero."); end
    rd_en = 0; // Disable read
  endtask

  // Task to test writing non-zero data
  task test_write_nonzero();
    wr_data = 8'hAB; // Write non-zero data
    wr_en = 1;
    #10; // Wait for one clock cycle
    wr_en = 0; // Disable write
    #10; // Wait for one clock cycle to allow FIFO to process

    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing non-zero data."); end
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing non-zero data."); end
    
    // Check if the read data matches the written non-zero value
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle to allow read
    if (rd_data !== 8'hAB) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read data should be AB after writing AB."); end
    rd_en = 0; // Disable read
  endtask

  // Task to test writing disabled
  task test_write_disabled();
    wr_data = 8'hCD; // Attempt to write while disabled
    wr_en = 0; // Disable write
    #10; // Wait for one clock cycle to allow FIFO to process

    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full when write is disabled."); end
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty when write is disabled."); end
    
    // Ensure that the read data does not match the attempted write
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle to allow read
    if (rd_data === 8'hCD) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read data should not be CD after writing disabled."); end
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

    if (!full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing DP entries."); end
  endtask

endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
    reg __req_done = 1'b0;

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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should not be full yet."); end
      end
    end
    wr_en = 0;

    // Read data from FIFO
    rd_en = 1;
    for (int i = 0; i < DP; i++) begin
      #14; // Wait for read clock edge
      if (empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should not be empty."); end
      end
      if (rd_data !== i) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected data %0d, got %0d.", i, rd_data); end
      end
    end
    rd_en = 0;

    // Check if FIFO is empty after all reads
    #14; // Wait for read clock edge
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after all reads."); end
    end

    // Check read disabled
    rd_en = 0;
    #14; // Wait for read clock edge
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should still be empty when read is disabled."); end
    end

    // Check reading when FIFO is empty
    rd_en = 1;
    #14; // Wait for read clock edge
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty, cannot read."); end
    end

    // Check reading zero entries
    rd_en = 0;
    #14; // Wait for read clock edge
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty when read is disabled."); end
    end

    // Check reading last address
    wr_en = 1;
    wr_data = 99; // Arbitrary data
    #10; // Wait for write clock edge
    wr_en = 0;
    rd_en = 1;
    #14; // Wait for read clock edge
    if (rd_data !== 99) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected last data 99, got %0d.", rd_data); end
    end

    // Final checks
    rd_en = 0;
    #14; // Wait for read clock edge
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after reading last entry."); end
    end

    // All tests passed
    $display("PASS: [REQ_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_FULL_FLAGS =====
module tb_REQ_FULL_FLAGS;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full yet."); end
      end
      if (i >= almost_full_threshold && !afull) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full."); end
      end
      write_count++;
    end

    // Check full condition
    wr_en = 1;
    wr_data = 99; // Arbitrary data
    @(posedge wr_clk);
    if (!full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be full."); end
    end

    // Deassert write enable and check flags
    wr_en = 0;
    @(posedge wr_clk); // Wait for the clock edge after disabling write
    // Allow time for internal state to settle
    @(posedge wr_clk); // Additional clock edge to ensure state update
    if (!full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should remain full after write disable."); end
    end
    if (afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full after write disable."); end
    end

    // Read data to clear full condition
    rd_en = 1;
    for (int i = 0; i < max_count; i++) begin
      @(posedge rd_clk);
      if (empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be empty."); end
      end
      if (i == max_count - 1 && !empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be empty after reading all data."); end
      end
    end

    // Check flags after reading
    @(posedge rd_clk);
    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reading all data."); end
    end
    if (!aempty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost empty after reading all data."); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reset."); end
    end
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be empty after reset."); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_EMPTY_FLAGS =====
module tb_REQ_EMPTY_FLAGS;
    reg __req_done = 1'b0;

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

    // Allow time for the FIFO to stabilize after reset
    #10;

    // Test empty and almost-empty flags
    test_empty_flags();

    // End simulation
    $display("PASS: [REQ_EMPTY_FLAGS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test empty and almost-empty flags
  task test_empty_flags;
    // Check initial empty state
    @(posedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Initial empty flag should be asserted."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Initial almost-empty flag should be asserted."); end

    // Write data to FIFO
    @(posedge wr_clk);
    wr_en = 1;
    wr_data = 8'hAA; // Write some data
    @(posedge wr_clk);
    wr_en = 0;

    // Check flags after writing
    @(posedge rd_clk);
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be deasserted after write."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost-empty flag should be asserted after write."); end

    // Read data from FIFO
    @(posedge rd_clk);
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Check flags after reading
    @(posedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be asserted after read."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost-empty flag should be asserted after read."); end

    // Fill FIFO to test almost-empty condition
    repeat (DP-1) begin
      @(posedge wr_clk);
      wr_en = 1;
      wr_data = $random; // Write random data
    end
    @(posedge wr_clk);
    wr_en = 0;

    // Check almost-empty flag
    @(posedge rd_clk);
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost-empty flag should be asserted when one entry is left."); end

    // Read last entry
    @(posedge rd_clk);
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Check flags after reading last entry
    @(posedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be asserted after reading last entry."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost-empty flag should be asserted after reading last entry."); end
  endtask

endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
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
    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after one write"); end

    // Read data from FIFO
    rd_en = 1;
    #10;
    rd_en = 0;
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty after one read"); end

    // Check read data
    if (rd_data !== wr_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch"); end

    // Simulate additional writes and reads
    repeat(3) begin
      wr_data = $random;
      wr_en = 1;
      #10;
      wr_en = 0;

      // Check empty before reading
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before read"); end
      rd_en = 1;
      #10;
      rd_en = 0;
    end

    // Final checks
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after all reads"); end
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
      if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full yet"); end
    end

    // Check almost full condition
    if (!afull) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be almost full"); end

    // Read one item
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before read"); end
    rd_en = 1;
    #10;
    rd_en = 0;

    // Check that FIFO is not almost full anymore
    if (afull) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be almost full after one read"); end

    // Fill FIFO completely
    wr_en = 1;
    #10;
    wr_en = 0;

    // Check full condition
    if (!full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full after filling"); end

    // Read all items
    for (int i = 0; i < DP; i++) begin
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before read"); end
      rd_en = 1;
      #10;
      rd_en = 0;
    end

    // Check empty condition
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after all reads"); end
  endtask

endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
    reg __req_done = 1'b0;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT signals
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
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;
    #15;
    wr_reset_n = 1;
    rd_reset_n = 1;

    // Test writing and reading with wraparound
    test_pointer_wraparound();

    // End simulation
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test pointer wraparound
  task test_pointer_wraparound();
    integer i;
    reg [W-1:0] expected_data [0:DP-1];
    integer write_count, read_count;

    // Initialize expected data
    for (i = 0; i < DP; i++) begin
      expected_data[i] = i;
    end

    // Write data to FIFO
    for (write_count = 0; write_count < DP; write_count++) begin
      wr_en = 1;
      wr_data = expected_data[write_count];
      @(posedge wr_clk);
      wr_en = 0;
      // Wait for FIFO to process the write
      @(posedge wr_clk);
      // Check full condition
      if (write_count == DP - 1 && !full) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after writing DP entries"); end
      end
    end

    // Read data from FIFO
    for (read_count = 0; read_count < DP; read_count++) begin
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;
      // Wait for FIFO to process the read
      @(posedge rd_clk);
      // Check empty condition
      if (read_count == DP - 1 && !empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading DP entries"); end
      end
      // Check read data
      if (rd_data !== expected_data[read_count]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch: expected %0d, got %0d", expected_data[read_count], rd_data); end
      end
    end

    // Test wraparound by writing again
    for (write_count = 0; write_count < DP; write_count++) begin
      wr_en = 1;
      wr_data = expected_data[write_count];
      @(posedge wr_clk);
      wr_en = 0;
      // Wait for FIFO to process the write
      @(posedge wr_clk);
      // Check full condition
      if (write_count == DP - 1 && !full) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after writing DP entries again"); end
      end
    end

    // Read data again to check wraparound
    for (read_count = 0; read_count < DP; read_count++) begin
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;
      // Wait for FIFO to process the read
      @(posedge rd_clk);
      // Check empty condition
      if (read_count == DP - 1 && !empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading DP entries again"); end
      end
      // Check read data
      if (rd_data !== expected_data[read_count]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch on wraparound: expected %0d, got %0d", expected_data[read_count], rd_data); end
      end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
module tb_REQ_INDEPENDENT_OPERATION;
    reg __req_done = 1'b0;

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

  // Reset procedure
  initial begin
    wr_reset_n = 0;
    rd_reset_n = 0;
    #15;
    wr_reset_n = 1;
    rd_reset_n = 1;
  end

  // Test variables
  integer i;
  logic [W-1:0] expected_data[0:DP-1];
  integer write_count = 0;
  integer read_count = 0;

  // Task to write data to FIFO
  task write_fifo(logic [W-1:0] data);
    begin
      @(posedge wr_clk);
      wr_en = 1;
      wr_data = data;
      @(posedge wr_clk);
      wr_en = 0;
      wr_data = '0; // Clear data
      write_count++;
      #10; // Allow time for FIFO to update
      check_fifo_status();
    end
  endtask

  // Task to read data from FIFO
  task read_fifo();
    begin
      @(posedge rd_clk);
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;
      read_count++;
      #10; // Allow time for FIFO to update
      check_fifo_status();
    end
  endtask

  // Check FIFO status
  task check_fifo_status();
    begin
      // Check full condition
      if (write_count >= DP && !full) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be full"); end
      end
      // Check empty condition
      if (read_count == write_count && !empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty"); end
      end
      // Check almost full condition
      if (write_count >= (DP - 1) && !afull) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be almost full"); end
      end
      // Check almost empty condition
      if (read_count >= (DP - 1) && !aempty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be almost empty"); end
      end
    end
  endtask

  // Main test procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    rd_en = 0;
    wr_data = '0;

    // Write data to FIFO
    for (i = 0; i < DP; i++) begin
      write_fifo(i);
      expected_data[i] = i; // Store expected data
    end

    // Read data from FIFO
    for (i = 0; i < DP; i++) begin
      read_fifo();
      if (rd_data !== expected_data[i]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d", expected_data[i], rd_data); end
      end
    end

    // Final checks
    if (write_count != read_count) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write and read counts do not match"); end
    end

    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_READ u_REQ_READ();
    tb_REQ_FULL_FLAGS u_REQ_FULL_FLAGS();
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_FULL_FLAGS.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
