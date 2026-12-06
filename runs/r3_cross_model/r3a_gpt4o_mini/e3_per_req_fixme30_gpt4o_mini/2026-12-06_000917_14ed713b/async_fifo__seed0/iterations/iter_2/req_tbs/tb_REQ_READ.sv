module tb_REQ_READ;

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
    $finish;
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
      $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data.");
    end
    if (rd_data !== 8'hAA) begin
      $fatal(1, "FAIL: [REQ_READ] Expected 0xAA, got %0h", rd_data);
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
      $fatal(1, "FAIL: [REQ_READ] Expected 0xAA, got %0h when read disabled", rd_data);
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
      $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data.");
    end
    if (rd_data !== 8'hBB) begin
      $fatal(1, "FAIL: [REQ_READ] Expected 0xBB, got %0h when reading zero", rd_data);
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
      $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data.");
    end
    if (rd_data !== 8'hCC) begin
      $fatal(1, "FAIL: [REQ_READ] Expected 0xCC, got %0h when reading nonzero", rd_data);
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
      $fatal(1, "FAIL: [REQ_READ] FIFO is empty when it should have data.");
    end
    if (rd_data !== 8'hDD) begin
      $fatal(1, "FAIL: [REQ_READ] Expected 0xDD, got %0h when reading last address", rd_data);
    end
    rd_en = 0; // Disable read
  endtask

endmodule
