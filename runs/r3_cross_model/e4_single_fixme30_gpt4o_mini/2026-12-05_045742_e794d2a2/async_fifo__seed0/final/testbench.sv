module tb_async_fifo;

  // Parameters
  parameter W = 8;
  parameter DP = 4;
  parameter WR_FAST = 1;
  parameter RD_FAST = 1;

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
  async_fifo #(.W(W), .DP(DP), .WR_FAST(WR_FAST), .RD_FAST(RD_FAST)) dut (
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
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;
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
    // Check initial conditions after reset
    if (!empty) $fatal(1, "[REQ_RESET] FAIL: FIFO should be empty after reset");
    if (full) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be full after reset");
    if (aempty) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be almost empty after reset");
    if (afull) $fatal(1, "[REQ_RESET] FAIL: FIFO should not be almost full after reset");
  endtask

  // Task to test write functionality
  task test_write();
    wr_en = 1;
    for (int i = 0; i < DP; i++) begin
      wr_data = i;
      #10; // Wait for the write to take effect
      if (full) $fatal(1, "[REQ_WRITE] FAIL: FIFO should not be full after writing data");
    end
    wr_en = 0;
    #20; // Allow time for FIFO to update
  endtask

  // Task to test read functionality
  task test_read();
    rd_en = 1;
    for (int i = 0; i < DP; i++) begin
      #10; // Wait for the read to take effect
      if (empty) $fatal(1, "[REQ_READ] FAIL: FIFO should not be empty while reading data");
      if (rd_data !== i) $fatal(1, "[REQ_READ] FAIL: Read data mismatch, expected %0d, got %0d", i, rd_data);
    end
    rd_en = 0;
    #20; // Allow time for FIFO to update
  endtask

  // Task to test full flags
  task test_full_flags();
    wr_en = 1;
    for (int i = 0; i < DP; i++) begin
      wr_data = i;
      #10; // Wait for the write to take effect
    end
    wr_en = 0;
    #20; // Allow time for FIFO to update

    if (!full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should be full after writing DP entries");
    wr_data = 99; // Attempt to write when full
    #10; // Wait for the write to take effect
    if (full) $fatal(1, "[REQ_FULL_FLAGS] FAIL: FIFO should still be full after attempted write");
  endtask

  // Task to test empty flags
  task test_empty_flags();
    rd_en = 1;
    for (int i = 0; i < DP; i++) begin
      #10; // Wait for the read to take effect
    end
    rd_en = 0;
    #20; // Allow time for FIFO to update

    if (!empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: FIFO should be empty after reading all entries");
    rd_en = 1; // Attempt to read when empty
    #10; // Wait for the read to take effect
    if (empty) $fatal(1, "[REQ_EMPTY_FLAGS] FAIL: FIFO should still be empty after attempted read");
  endtask

  // Task to test clock domain synchronization
  task test_clock_domain_sync();
    wr_en = 1;
    wr_data = 8'hAA;
    #10; // Wait for the write to take effect
    wr_en = 0;
    rd_en = 1;
    #10; // Wait for the read to take effect
    if (rd_data !== 8'hAA) $fatal(1, "[REQ_CLOCK_DOMAIN_SYNC] FAIL: Read data mismatch after sync");
    rd_en = 0;
  endtask

  // Task to test pointer wraparound
  task test_pointer_wraparound();
    wr_en = 1;
    for (int i = 0; i < DP; i++) begin
      wr_data = i;
      #10; // Wait for the write to take effect
    end
    wr_en = 0;
    #20; // Allow time for FIFO to update

    // Check wraparound
    wr_en = 1;
    wr_data = DP; // Attempt to write again
    #10; // Wait for the write to take effect
    if (full) $fatal(1, "[REQ_POINTER_WRAPAROUND] FAIL: FIFO should not be full after wraparound write");
    wr_en = 0;
  endtask

  // Task to test independent operation
  task test_independent_operation();
    wr_en = 1;
    wr_data = 8'h55;
    #10; // Wait for the write to take effect
    wr_en = 0;
    rd_en = 1;
    #10; // Wait for the read to take effect
    if (rd_data !== 8'h55) $fatal(1, "[REQ_INDEPENDENT_OPERATION] FAIL: Read data mismatch during independent operation");
    rd_en = 0;
  endtask

endmodule
