module tb_async_fifo;

  // Parameters
  localparam W = 8;
  localparam DP = 4;
  localparam FULL_DP = DP;
  localparam EMPTY_DP = 1'b0;

  // DUT Signals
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
    #10;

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
    @(posedge wr_clk);
    if (!empty) $fatal(1, "[REQ_RESET] FAIL: FIFO should be empty after reset");
    if (full) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be full after reset");
    if (aempty) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be almost empty after reset");
    if (afull) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be almost full after reset");
  endtask

  // Task to test write functionality
  task test_write();
    // Write zero
    wr_en = 1;
    wr_data = 8'h00;
    @(posedge wr_clk);
    @(posedge wr_clk); // Wait for FIFO to process
    if (empty) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be empty after write");

    // Write non-zero
    wr_data = 8'hAA;
    @(posedge wr_clk);
    @(posedge wr_clk); // Wait for FIFO to process
    if (empty) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be empty after write");

    // Write disabled
    wr_en = 0;
    wr_data = 8'hBB;
    @(posedge wr_clk);
    @(posedge wr_clk); // Wait for FIFO to process
    if (empty) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be empty after write disabled");

    // Write last address
    wr_en = 1;
    wr_data = 8'hCC;
    repeat (DP-1) @(posedge wr_clk);
    @(posedge wr_clk); // Wait for FIFO to process
    if (!full) $fatal(1, "[REQ_WRITE] FAIL: FIFO should be full after writing DP entries");
  endtask

  // Task to test read functionality
  task test_read();
    // Read enabled
    rd_en = 1;
    @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (empty) $fatal(1, "[REQ_READ] FAIL: FIFO should not be empty after read enabled");

    // Read disabled
    rd_en = 0;
    @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (!empty) $fatal(1, "[REQ_READ] FAIL: FIFO should still have data after read disabled");

    // Read last address
    rd_en = 1;
    repeat (DP) @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (!empty) $fatal(1, "[REQ_READ] FAIL: FIFO should be empty after reading all entries");
  endtask

  // Task to test full flags
  task test_full_flags();
    wr_en = 1;
    wr_data = 8'hFF;
    repeat (DP) @(posedge wr_clk);
    @(posedge wr_clk); // Wait for FIFO to process
    if (!full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should be full");

    wr_en = 0;
    @(posedge wr_clk);
    @(posedge wr_clk); // Wait for FIFO to process
    if (full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should not be full after read");
  endtask

  // Task to test empty flags
  task test_empty_flags();
    rd_en = 1;
    repeat (DP) @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (!empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: FIFO should be empty after reading all entries");

    rd_en = 0;
    @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (!empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: FIFO should still be empty after read disabled");
  endtask

  // Task to test clock domain synchronization
  task test_clock_domain_sync();
    // Write some data
    wr_en = 1;
    wr_data = 8'h01;
    @(posedge wr_clk);
    wr_data = 8'h02;
    @(posedge wr_clk);
    wr_data = 8'h03;
    wr_en = 0;

    // Read in another clock domain
    rd_en = 1;
    repeat (3) @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (rd_data !== 8'h01) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: Expected data mismatch");
    if (rd_data !== 8'h02) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: Expected data mismatch");
    if (rd_data !== 8'h03) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: Expected data mismatch");
  endtask

  // Task to test pointer wraparound
  task test_pointer_wraparound();
    wr_en = 1;
    wr_data = 8'hFF;
    repeat (DP) @(posedge wr_clk);
    wr_en = 0;

    // Check occupancy
    @(posedge wr_clk); // Wait for FIFO to process
    if (!full) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: FIFO should be full after wraparound");

    // Read all data
    rd_en = 1;
    repeat (DP) @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (!empty) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: FIFO should be empty after reading all entries");
  endtask

  // Task to test independent operation
  task test_independent_operation();
    // Write while reading
    wr_en = 1;
    wr_data = 8'hAA;
    @(posedge wr_clk);
    rd_en = 1;
    @(posedge rd_clk);
    @(posedge rd_clk); // Wait for FIFO to process
    if (rd_data !== 8'hAA) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: Data mismatch during independent operation");

    // Disable read and write
    wr_en = 0;
    rd_en = 0;
    @(posedge wr_clk);
    @(posedge rd_clk);
  endtask

endmodule
