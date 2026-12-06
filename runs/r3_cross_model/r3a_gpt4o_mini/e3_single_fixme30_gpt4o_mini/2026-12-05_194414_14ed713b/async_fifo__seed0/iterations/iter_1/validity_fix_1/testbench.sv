module tb_async_fifo;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO
  localparam FULL_DP = DP; // Full threshold
  localparam EMPTY_DP = 0; // Empty threshold

  // DUT signals
  reg wr_clk, wr_reset_n, wr_en;
  reg [W-1:0] wr_data;
  reg rd_clk, rd_reset_n, rd_en;
  wire [W-1:0] rd_data;
  wire full, empty, afull, aempty;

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

  // Test procedure
  initial begin
    // Reset both domains
    wr_reset_n = 0;
    rd_reset_n = 0;
    #10;
    wr_reset_n = 1;
    rd_reset_n = 1;
    #10; // Allow time for reset to settle

    // Test cases
    test_reset();
    test_write();
    test_read();
    test_full_flags();
    test_empty_flags();
    test_clock_domain_sync();
    test_pointer_wraparound();
    test_independent_operation();

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to test reset functionality
  task test_reset();
    // Check initial state after reset
    @(posedge wr_clk);
    if (!empty) $fatal(1, "[REQ_RESET] FAIL: FIFO should be empty after reset");
    if (full) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be full after reset");
    if (!aempty) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be almost empty after reset");
    if (!afull) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be almost full after reset");
  endtask

  // Task to test write functionality
  task test_write();
    wr_en = 1;
    wr_data = 8'hAA; // Write data
    @(posedge wr_clk);
    if (empty) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be empty after write");
    if (full) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be full after write");
    
    // Write more data
    wr_data = 8'hBB;
    @(posedge wr_clk);
    if (empty) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be empty after second write");
    
    // Disable write
    wr_en = 0;
    @(posedge wr_clk);
    if (full) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be full when write is disabled");
    
    // Write at last address
    wr_en = 1;
    wr_data = 8'hCC;
    repeat(DP-2) @(posedge wr_clk); // Fill FIFO
    if (!full) $fatal(1, "[REQ_WRITE] FAIL: FIFO should be full after filling");
  endtask

  // Task to test read functionality
  task test_read();
    rd_en = 1;
    @(posedge rd_clk);
    if (empty) $fatal(1, "[REQ_READ] FAIL: FIFO should not be empty after read enabled");
    
    // Read data
    @(posedge rd_clk);
    if (rd_data !== 8'hAA) $fatal(1, "[REQ_READ] FAIL: Read data mismatch");
    
    // Disable read
    rd_en = 0;
    @(posedge rd_clk);
    if (!empty) $fatal(1, "[REQ_READ] FAIL: FIFO should not be empty when read is disabled");
    
    // Read last address
    rd_en = 1;
    repeat(DP-1) @(posedge rd_clk); // Read remaining data
    if (!empty) $fatal(1, "[REQ_READ] FAIL: FIFO should be empty after reading all data");
  endtask

  // Task to test full flags
  task test_full_flags();
    wr_en = 1;
    repeat(DP) @(posedge wr_clk); // Fill FIFO
    if (!full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should be full");
    if (!afull) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should be almost full");
    
    // Dequeue one item
    rd_en = 1;
    @(posedge rd_clk);
    if (full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should not be full after one read");
  endtask

  // Task to test empty flags
  task test_empty_flags();
    rd_en = 1;
    repeat(DP-1) @(posedge rd_clk); // Empty FIFO
    if (!empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: FIFO should be empty");
    if (!aempty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: FIFO should be almost empty");
  endtask

  // Task to test clock domain synchronization
  task test_clock_domain_sync();
    wr_en = 1;
    wr_data = 8'hDD;
    @(posedge wr_clk);
    rd_en = 1;
    @(posedge rd_clk);
    if (rd_data !== 8'hDD) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: Read data mismatch after sync");
  endtask

  // Task to test pointer wraparound
  task test_pointer_wraparound();
    wr_en = 1;
    repeat(DP) @(posedge wr_clk); // Fill FIFO
    if (!full) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: FIFO should be full");
    
    // Read all data
    rd_en = 1;
    repeat(DP) @(posedge rd_clk);
    if (!empty) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: FIFO should be empty after reading all");
  endtask

  // Task to test independent operation
  task test_independent_operation();
    wr_en = 1;
    wr_data = 8'hEE;
    @(posedge wr_clk);
    wr_en = 0; // Disable write
    rd_en = 1; // Enable read
    @(posedge rd_clk);
    if (rd_data !== 8'hEE) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: Read data mismatch during independent operation");
  endtask

endmodule
