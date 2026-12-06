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
    #10; // Allow time for the DUT to stabilize

    // Check initial conditions after reset
    if (!full) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after reset."); end
    if (!empty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after reset."); end
    if (afull) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost full after reset."); end
    if (aempty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost empty after reset."); end

    // Test writing to FIFO
    wr_en = 1;
    wr_data = 8'hAA; // Write some data
    #10;
    if (full) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after one write."); end
    if (empty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be empty after one write."); end
    if (!aempty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be almost empty after one write."); end

    // Read from FIFO
    rd_en = 1;
    #10;
    if (rd_data !== 8'hAA) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read data does not match written data."); end
    if (!empty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after read."); end
    
    // Final checks
    if (full) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after read."); end
    if (afull) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost full after read."); end
    if (!aempty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be almost empty after read."); end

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
    // Reset the DUT
    wr_reset_n = 0;
    rd_reset_n = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;
    #10;

    // Test cases
    test_write_zero();
    test_write_nonzero();
    test_write_disabled();
    test_write_last_address();

    $display("PASS: [REQ_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to write zero
  task test_write_zero();
    wr_en = 1;
    wr_data = 0;
    #10; // Wait for one clock cycle

    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing zero."); end
    end

    // Read back data to check FIFO state
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing zero."); end
    end

    // Check if the data is written correctly
    if (rd_data !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected rd_data to be 0 after writing zero."); end
    end
    rd_en = 0; // Disable read
  endtask

  // Task to write non-zero data
  task test_write_nonzero();
    wr_en = 1;
    wr_data = 8'hA5; // Non-zero data
    #10; // Wait for one clock cycle

    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after writing non-zero data."); end
    end

    // Read back data to check FIFO state
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after writing non-zero data."); end
    end

    // Check if the data is written correctly
    if (rd_data !== 8'hA5) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected rd_data to be 0xA5 after writing non-zero data."); end
    end
    rd_en = 0; // Disable read
  endtask

  // Task to test disabled write
  task test_write_disabled();
    wr_en = 0; // Disable write
    wr_data = 8'hFF; // Attempt to write data
    #10; // Wait for one clock cycle

    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after disabled write."); end
    end

    // Read back data to check FIFO state
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be empty after disabled write."); end
    end

    // Check if the data remains unchanged
    if (rd_data !== 8'hA5) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected rd_data to remain 0xA5 after disabled write."); end
    end
    rd_en = 0; // Disable read
  endtask

  // Task to test writing at the last address
  task test_write_last_address();
    wr_en = 1;
    for (int i = 0; i < DP; i++) begin
      wr_data = i; // Write data
      #10; // Wait for one clock cycle
    end

    if (!full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing to last address."); end
    end

    // Attempt to write again
    wr_data = 8'h2;
    #10; // Wait for one clock cycle

    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should still be full after attempting to write."); end
    end

    // Read to consume data
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    rd_en = 0; // Disable read
  endtask

endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected rd_data = 0xAA, got rd_data = 0x%0h", rd_data); end
    end

    #10; // Read second data
    if (rd_data !== 8'hBB) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected rd_data = 0xBB, got rd_data = 0x%0h", rd_data); end
    end

    // Check empty condition after reading all data
    rd_en = 0; // Disable read
    #10;
    if (!empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected FIFO to be empty after reading all data"); end
    end

    // Check read disabled
    rd_en = 0; // Disable read
    #10;
    if (rd_data !== 8'hBB) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected rd_data to remain unchanged when read is disabled"); end
    end

    // Check read zero
    rd_en = 1; // Enable read
    #10; // Read should still be empty
    if (rd_data !== 8'hBB) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected rd_data to be unchanged when reading from empty FIFO"); end
    end

    // Check read nonzero
    wr_en = 1; // Enable write
    wr_data = 8'hCC; // Write new data
    #10; // Wait for write
    wr_en = 0; // Disable write
    rd_en = 1; // Enable read
    #10; // Read new data
    if (rd_data !== 8'hCC) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected rd_data = 0xCC, got rd_data = 0x%0h", rd_data); end
    end

    // Check read last address
    rd_en = 0; // Disable read
    #10;
    if (rd_data !== 8'hCC) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected rd_data to remain unchanged when read is disabled"); end
    end

    // Final checks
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
    begin __req_done = 1'b1; wait (!__req_done); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be full after writing %0d items", DP); end
    end

    // Check almost full condition
    if (!afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full after writing %0d items", DP); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should still be full after attempting to write one more item"); end
    end

    // Read one item to create space
    rd_en = 1;
    #10; // Wait for the read operation to settle
    rd_en = 0;
    #10; // Wait for the next clock edge

    // Check full condition
    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reading one item"); end
    end

    // Check almost full condition
    if (afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full after reading one item"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full after writing %0d items", DP - 1); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be empty after reading all items"); end
    end

    // Check almost empty condition
    if (!aempty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost empty after reading all items"); end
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
    #15; // Wait for a few clock cycles
    wr_reset_n = 1;
    rd_reset_n = 1;

    // Allow time for the DUT to stabilize after reset
    #10; // Wait for a few clock cycles after reset

    // Test empty and almost empty conditions
    check_empty_conditions();
    
    // Fill the FIFO
    fill_fifo();

    // Check empty and almost empty conditions again
    check_empty_conditions();

    // Read from FIFO
    read_fifo();

    // Final checks
    check_empty_conditions();

    // End simulation
    $display("PASS: [REQ_EMPTY_FLAGS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to fill the FIFO
  task fill_fifo;
    integer i;
    begin
      for (i = 0; i < DP; i++) begin
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = i;
        if (full) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be full while writing."); end
        end
      end
      @(posedge wr_clk);
      wr_en = 0; // Stop writing
    end
  endtask

  // Task to read from the FIFO
  task read_fifo;
    begin
      @(posedge rd_clk);
      rd_en = 1;
      while (!empty) begin
        @(posedge rd_clk);
        if (empty) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be empty while reading."); end
        end
      end
      rd_en = 0; // Stop reading
    end
  endtask

  // Task to check empty and almost empty conditions
  task check_empty_conditions;
    begin
      // Check initial empty condition
      @(posedge rd_clk);
      if (!empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be empty after reset."); end
      end
      if (!aempty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be almost empty after reset."); end
      end

      // Check after filling FIFO
      @(posedge rd_clk);
      if (empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be empty after filling."); end
      end
      if (aempty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be almost empty after filling."); end
      end

      // Check after reading FIFO
      @(posedge rd_clk);
      if (!empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be empty after reading all data."); end
      end
      if (!aempty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be almost empty after reading all data."); end
      end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT signals
  logic wr_clk, wr_reset_n, wr_en;
  logic [W-1:0] wr_data;
  logic rd_clk, rd_reset_n, rd_en;
  logic [W-1:0] rd_data;
  logic full, empty, afull, aempty;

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
      #10 wr_clk = ~wr_clk; // 20 time units period for write clock
      #15 rd_clk = ~rd_clk; // 30 time units period for read clock
    end
  end

  // Reset procedure
  initial begin
    wr_reset_n = 0;
    rd_reset_n = 0;
    #20; // Hold reset for longer to ensure DUT resets
    wr_reset_n = 1;
    rd_reset_n = 1;
  end

  // Test procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;

    // Wait for reset to complete
    @(negedge wr_reset_n);
    @(negedge rd_reset_n);

    // Test synchronization of write pointer
    test_write_pointer_sync();

    // Test synchronization of read pointer
    test_read_pointer_sync();

    // If all tests pass
    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test write pointer synchronization
  task test_write_pointer_sync();
    // Write data into FIFO until full
    for (int i = 0; i < DP; i++) begin
      wr_en = 1;
      wr_data = $random;
      @(posedge wr_clk);
      wr_en = 0;

      // Wait for FIFO state to settle
      #1;

      // Check if FIFO is full
      if (i == DP - 1 && !full) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full after writing DP entries."); end
      end else if (full && i < DP - 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full before writing DP entries."); end
      end
    end
  endtask

  // Task to test read pointer synchronization
  task test_read_pointer_sync();
    // Read data from FIFO until empty
    for (int i = 0; i < DP; i++) begin
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;

      // Wait for FIFO state to settle
      #1;

      // Check if FIFO is empty
      if (i == DP - 1 && !empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading DP entries."); end
      end else if (empty && i < DP - 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty before reading DP entries."); end
      end
    end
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
    #15; // Wait for a few clock cycles
    wr_reset_n = 1;
    rd_reset_n = 1;

    // Test writing and reading with wraparound
    test_pointer_wraparound();

    // End simulation
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test pointer wraparound
  task test_pointer_wraparound;
    integer i;
    reg [W-1:0] expected_data [0:DP-1];
    reg [W-1:0] read_data;
    integer write_count, read_count;

    // Initialize expected data
    for (i = 0; i < DP; i++) begin
      expected_data[i] = i;
    end

    // Write data to FIFO
    write_count = 0;
    for (i = 0; i < DP; i++) begin
      @(posedge wr_clk);
      wr_en = 1;
      wr_data = expected_data[i];
      write_count++;
      if (full) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be full after writing %0d items", write_count); end
      end
    end
    wr_en = 0;

    // Allow some time for the FIFO to process writes
    @(posedge wr_clk);

    // Read data from FIFO
    read_count = 0;
    for (i = 0; i < DP; i++) begin
      @(posedge rd_clk);
      rd_en = 1;
      if (empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be empty after reading %0d items", read_count); end
      end
      read_data = rd_data;
      if (read_data !== expected_data[i]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at index %0d: expected %0d, got %0d", i, expected_data[i], read_data); end
      end
      read_count++;
      @(posedge rd_clk); // Wait for the next clock cycle before reading again
    end
    rd_en = 0;

    // Check wraparound behavior
    @(posedge wr_clk);
    wr_en = 1;
    wr_data = expected_data[0]; // Write again after wraparound
    @(posedge wr_clk);
    wr_en = 0;

    // Allow some time for the FIFO to process the write
    @(posedge rd_clk);
    rd_en = 1;
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be empty after wraparound write"); end
    end
    read_data = rd_data;
    if (read_data !== expected_data[0]) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch after wraparound: expected %0d, got %0d", expected_data[0], read_data); end
    end
    rd_en = 0;
  endtask

endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
module tb_REQ_INDEPENDENT_OPERATION;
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

  // Write only scenario
  task write_only();
    begin
      wr_en = 1;
      for (i = 0; i < DP; i++) begin
        @(posedge wr_clk);
        wr_data = i;
        expected_data[write_count] = i;
        write_count++;
        if (full) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be full yet."); end
        end
      end
      @(posedge wr_clk);
      wr_en = 0;
    end
  endtask

  // Read only scenario
  task read_only();
    begin
      rd_en = 1;
      for (i = 0; i < DP; i++) begin
        @(posedge rd_clk);
        if (empty) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be empty yet."); end
        end
        if (rd_data !== expected_data[read_count]) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d", expected_data[read_count], rd_data); end
        end
        read_count++;
      end
      @(posedge rd_clk);
      rd_en = 0;
    end
  endtask

  // Both enabled scenario
  task both_enabled();
    begin
      wr_en = 1;
      rd_en = 1;
      for (i = 0; i < DP; i++) begin
        @(posedge wr_clk);
        wr_data = i;
        expected_data[write_count] = i;
        write_count++;
        if (full) begin
          wr_en = 0; // Stop writing if full
        end
        @(posedge rd_clk);
        if (read_count < write_count) begin
          if (rd_data !== expected_data[read_count]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d", expected_data[read_count], rd_data); end
          end
          read_count++;
        end
      end
      @(posedge wr_clk);
      wr_en = 0;
      @(posedge rd_clk);
      rd_en = 0;
    end
  endtask

  // Both disabled scenario
  task both_disabled();
    begin
      wr_en = 0;
      rd_en = 0;
      @(posedge wr_clk);
      if (!empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty when both are disabled."); end
      end
      @(posedge rd_clk);
      if (!empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty when both are disabled."); end
      end
    end
  endtask

  // Run tests
  initial begin
    // Wait for reset
    @(posedge wr_reset_n);
    @(posedge rd_reset_n);

    // Test scenarios
    write_only();
    read_only();
    both_enabled();
    both_disabled();

    // If all tests pass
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
