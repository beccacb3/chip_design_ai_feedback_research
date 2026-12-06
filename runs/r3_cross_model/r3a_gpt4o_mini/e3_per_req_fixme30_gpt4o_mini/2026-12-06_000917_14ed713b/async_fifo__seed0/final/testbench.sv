`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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
    #20; // Wait for additional clock cycles for stabilization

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
    wr_data = 8'hAA; // Sample data
    wr_en = 1; // Enable write
    #10; // Wait for one clock cycle
    wr_en = 0; // Disable write

    // Check FIFO status after write
    if (full) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after one write."); end
    if (empty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be empty after one write."); end
    if (!aempty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be almost empty after one write."); end
    if (aempty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost empty after one write."); end

    // Test reading from FIFO
    rd_en = 1; // Enable read
    #10; // Wait for one clock cycle
    rd_en = 0; // Disable read

    // Check FIFO status after read
    if (!empty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be empty after read."); end
    if (full) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be full after read."); end
    if (!aempty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should be almost empty after read."); end
    if (afull) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO should not be almost full after read."); end

    // Final check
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

  // Clock generation for write clock
  initial begin
    wr_clk = 0;
    forever #5 wr_clk = ~wr_clk; // 10 time units period
  end

  // Clock generation for read clock
  initial begin
    rd_clk = 0;
    forever #7 rd_clk = ~rd_clk; // 14 time units period
  end

  // Reset generation for write clock
  initial begin
    wr_reset_n = 0;
    #15;
    wr_reset_n = 1;
  end

  // Reset generation for read clock
  initial begin
    rd_reset_n = 0;
    #20;
    rd_reset_n = 1;
  end

  // Task to check FIFO status
  task check_fifo_status(input logic expected_full, input logic expected_empty);
    if (full !== expected_full) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected full: %b, got: %b", expected_full, full); end
    if (empty !== expected_empty) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected empty: %b, got: %b", expected_empty, empty); end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    wr_data = 0;
    rd_en = 0;

    // Wait for resets to complete
    @(negedge wr_reset_n);
    @(negedge rd_reset_n);

    // Test write_zero
    wr_en = 1;
    wr_data = 8'h00; // Write zero
    @(posedge wr_clk);
    check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'h00) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected data 0x00, got %h", rd_data); end

    // Test write_nonzero
    wr_data = 8'hAB; // Write non-zero
    @(posedge wr_clk);
    check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'hAB) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected data 0xAB, got %h", rd_data); end

    // Test write_disabled
    wr_en = 0; // Disable write
    wr_data = 8'hFF; // Attempt to write another value
    @(posedge wr_clk);
    check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'hAB) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected data 0xAB, got %h after disabled write", rd_data); end

    // Test write_last_address
    wr_en = 1; // Enable write again
    repeat(DP-1) begin
      wr_data = 8'hCD; // Write another value
      @(posedge wr_clk);
      check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty
    end
    
    // Write to last address
    @(posedge wr_clk);
    check_fifo_status(1'b1, 1'b0); // FIFO should be full after writing last address

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'hCD) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Expected data 0xCD, got %h", rd_data); end

    // If all checks pass
    $display("PASS: [REQ_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
    reg __req_done = 1'b0;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT Signals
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

  // Reset and stimulus generation
  initial begin
    // Reset the FIFO
    wr_reset_n = 0;
    rd_reset_n = 0;
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;
    #20;
    wr_reset_n = 1;
    rd_reset_n = 1;

    // Test sequence
    test_read_enabled();
    test_read_disabled();
    test_read_zero();
    test_read_nonzero();
    test_read_last_address();

    $display("PASS: [REQ_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to perform read enabled checks
  task test_read_enabled();
    wr_data = 8'hAA; // Write data
    wr_en = 1; // Enable write
    #10; // Wait for write to settle
    wr_en = 0; // Disable write

    // Ensure FIFO is not empty before reading
    rd_en = 1; // Enable read
    #10; // Wait for read to settle
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data."); end
    end
    if (rd_data !== 8'hAA) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected 0xAA, got %0h", rd_data); end
    end
    rd_en = 0; // Disable read
  endtask

  // Task to perform read disabled checks
  task test_read_disabled();
    wr_data = 8'hBB; // Write data
    wr_en = 1; // Enable write
    #10; // Wait for write to settle
    wr_en = 0; // Disable write

    // Attempt to read while disabled
    rd_en = 0; // Ensure read is disabled
    #10; // Wait for a cycle
    if (rd_data !== 8'hAA) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected 0xAA, got %0h when read disabled", rd_data); end
    end
  endtask

  // Task to perform read zero checks
  task test_read_zero();
    wr_data = 8'hBB; // Write data
    wr_en = 1; // Enable write
    #10; // Wait for write to settle
    wr_en = 0; // Disable write

    // Ensure FIFO is not empty before reading
    rd_en = 1; // Enable read
    #10; // Wait for read to settle
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data."); end
    end
    if (rd_data !== 8'hBB) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected 0xBB, got %0h when reading zero", rd_data); end
    end
    rd_en = 0; // Disable read
  endtask

  // Task to perform read nonzero checks
  task test_read_nonzero();
    wr_data = 8'hCC; // Write new data
    wr_en = 1; // Enable write
    #10; // Wait for write to settle
    wr_en = 0; // Disable write

    // Ensure FIFO is not empty before reading
    rd_en = 1; // Enable read
    #10; // Wait for read to settle
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data."); end
    end
    if (rd_data !== 8'hCC) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected 0xCC, got %0h when reading nonzero", rd_data); end
    end
    rd_en = 0; // Disable read
  endtask

  // Task to perform read last address checks
  task test_read_last_address();
    wr_data = 8'hDD; // Write last data
    wr_en = 1; // Enable write
    #10; // Wait for write to settle
    wr_en = 0; // Disable write

    // Ensure FIFO is not empty before reading
    rd_en = 1; // Enable read
    #10; // Wait for read to settle
    if (empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data."); end
    end
    if (rd_data !== 8'hDD) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Expected 0xDD, got %0h when reading last address", rd_data); end
    end
    rd_en = 0; // Disable read
  endtask

endmodule

// ===== Requirement Group: REQ_FULL_FLAGS =====
module tb_REQ_FULL_FLAGS;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full yet."); end
      end

      // Introduce a delay to allow FIFO to process the write
      #10; 

      // Check almost full condition
      if (afull && (expected_full_count < ALMOST_FULL_THRESHOLD)) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full yet."); end
      end

      expected_full_count++;
    end

    // Check full condition after filling
    wr_en = 1;
    wr_data = 99; // Arbitrary data
    #10; // Wait for the write clock edge
    if (!full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be full now."); end
    end
    if (!afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be almost full now."); end
    end

    // Deassert write enable and check flags
    wr_en = 0;
    #10; // Wait for the write clock edge
    if (!full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should still be full after wr_en deasserted."); end
    end
    if (!afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should still be almost full after wr_en deasserted."); end
    end

    // Read from FIFO to clear full condition
    rd_en = 1;
    #10; // Wait for the read clock edge
    rd_en = 0; // Stop reading
    expected_full_count--;

    // Check flags after reading
    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full after reading."); end
    end
    if (afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full after reading."); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should be empty now."); end
    end
    if (afull) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be almost full when empty."); end
    end
    if (full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] FIFO should not be full when empty."); end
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

    // Allow time for the DUT to stabilize after reset
    #10;

    // Test empty and almost empty flags
    test_empty_flags();
    
    // End simulation
    $display("PASS: [REQ_EMPTY_FLAGS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test empty and almost empty flags
  task test_empty_flags;
    // Check initial empty state
    @(posedge wr_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Initial empty flag should be asserted."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Initial almost empty flag should be asserted."); end

    // Write data to FIFO
    wr_en = 1;
    wr_data = 8'hAA; // Write some data
    @(posedge wr_clk);
    wr_en = 0;

    // Check flags after writing
    @(posedge rd_clk);
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be deasserted after write."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after write."); end

    // Read data from FIFO
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Check flags after reading
    @(posedge wr_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be asserted after read."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after read."); end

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
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be deasserted after writing and reading."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after writing and reading."); end

    // Read last data to empty FIFO
    rd_en = 1;
    @(posedge rd_clk);
    rd_en = 0;

    // Final check for empty and almost empty flags
    @(posedge wr_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Empty flag should be asserted after all data is read."); end
    if (!aempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Almost empty flag should be asserted after all data is read."); end
  endtask

endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;

  // Parameters
  parameter W = 8; // Data width
  parameter DP = 4; // Depth of FIFO

  // DUT Signals
  logic wr_clk, wr_reset_n, wr_en;
  logic [W-1:0] wr_data;
  logic full, afull;
  logic rd_clk, rd_reset_n, rd_en;
  logic empty, aempty;
  logic [W-1:0] rd_data;

  // DUT Instance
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

  // Clock Generation
  initial begin
    wr_clk = 0;
    rd_clk = 0;
    forever begin
      #5 wr_clk = ~wr_clk; // 10 time units period
      #5 rd_clk = ~rd_clk; // 10 time units period
    end
  end

  // Reset Task
  task reset();
    begin
      wr_reset_n = 0;
      rd_reset_n = 0;
      #10;
      wr_reset_n = 1;
      rd_reset_n = 1;
      #10;
    end
  endtask

  // Write Task
  task write_data(input logic [W-1:0] data);
    begin
      wr_en = 1;
      wr_data = data;
      #10; // Wait for one clock cycle
      wr_en = 0;
      #10; // Wait for the FIFO to settle
    end
  endtask

  // Read Task
  task read_data();
    begin
      rd_en = 1;
      #10; // Wait for one clock cycle
      rd_en = 0;
      #10; // Wait for the FIFO to settle
    end
  endtask

  // Check FIFO Status
  task check_fifo_status();
    begin
      if (empty !== 1'b1) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading all data."); end
      if (full !== 1'b0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after writes."); end
    end
  endtask

  // Test Procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;

    // Reset DUT
    reset();

    // Test Synchronization of Pointers
    // Scenario 1: Write and Read Pointer Alignment
    write_data(8'hAA); // Write data
    write_data(8'hBB); // Write data
    read_data(); // Read data
    read_data(); // Read data
    check_fifo_status(); // Check if FIFO is empty

    // Scenario 2: Write Pointer Pending
    write_data(8'hCC); // Write data
    if (full !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after one write."); end

    // Scenario 3: Read Pointer Pending
    read_data(); // Read data
    #10; // Wait for FIFO to settle
    check_fifo_status(); // Check if FIFO is empty

    // Scenario 4: Write Pointer Aligned
    write_data(8'hDD); // Write data
    write_data(8'hEE); // Write data
    if (full !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after two writes."); end

    // Final Check
    read_data(); // Read data
    read_data(); // Read data
    #10; // Wait for FIFO to settle
    check_fifo_status(); // Check if FIFO is empty

    // If all checks pass
    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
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
    // Reset the FIFO
    wr_reset_n = 0;
    rd_reset_n = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;
    #10;

    // Test write and read operations
    test_pointer_wraparound();
    
    // End simulation
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test pointer wraparound
  task test_pointer_wraparound();
    integer i;
    logic [W-1:0] expected_data[0:DP-1];
    logic [W-1:0] read_data;
    logic [3:0] write_count, read_count;

    // Initialize
    wr_en = 0;
    rd_en = 0;
    write_count = 0;
    read_count = 0;

    // Write data to FIFO
    for (i = 0; i < DP; i++) begin
      wr_data = i;
      wr_en = 1;
      #10; // Wait for write to settle
      wr_en = 0;
      expected_data[i] = wr_data;
      write_count++;
      check_full_empty(write_count, read_count);
    end

    // Read data from FIFO
    for (i = 0; i < DP; i++) begin
      rd_en = 1;
      #10; // Wait for read to settle
      read_data = rd_data;
      rd_en = 0;
      if (read_data !== expected_data[i]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at index %0d: expected %0d, got %0d", i, expected_data[i], read_data); end
      end
      read_count++;
      check_full_empty(write_count, read_count);
    end

    // Check wraparound behavior
    for (i = 0; i < DP; i++) begin
      wr_data = i + DP; // Write more data to wraparound
      wr_en = 1;
      #10; // Wait for write to settle
      wr_en = 0;
      if (full) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not accept more data when full"); end
      end
      expected_data[i] = wr_data;
      write_count++;
      check_full_empty(write_count, read_count);
    end

    // Read wrapped data
    for (i = 0; i < DP; i++) begin
      rd_en = 1;
      #10; // Wait for read to settle
      read_data = rd_data;
      rd_en = 0;
      if (read_data !== expected_data[i]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at wraparound index %0d: expected %0d, got %0d", i, expected_data[i], read_data); end
      end
      read_count++;
      check_full_empty(write_count, read_count);
    end
  endtask

  // Task to check full and empty conditions
  task check_full_empty(input logic [3:0] write_count, input logic [3:0] read_count);
    if (write_count == DP && !full) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after writing %0d items", write_count); end
    end
    if (read_count == DP && !empty) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading %0d items", read_count); end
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
      #5 wr_clk = ~wr_clk; // 10 time units period for write clock
      #10 rd_clk = ~rd_clk; // 20 time units period for read clock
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
        if (full) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be full yet."); end
        end
        expected_data[write_count] = i;
        write_count++;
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
        if (full) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be full when writing."); end
        end
        expected_data[write_count] = i;
        write_count++;
        
        @(posedge rd_clk); // Wait for read clock
        if (read_count < write_count) begin
          if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be empty when reading."); end
          end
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
      if (full) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be full when not writing."); end
      end
      @(posedge rd_clk);
      if (empty) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be empty when not reading."); end
      end
    end
  endtask

  // Run tests
  initial begin
    // Wait for reset
    @(posedge wr_reset_n);
    @(posedge rd_reset_n);

    // Execute test scenarios
    write_only();
    read_only();
    both_enabled();
    both_disabled();

    // Final check
    if (write_count !== read_count) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Not all data was read."); end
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
