module tb_async_fifo;

  // Parameters
  parameter W = 8; // Data width
  parameter DP = 4; // Depth of FIFO
  parameter FULL_DP = DP; // Full depth
  parameter EMPTY_DP = 1'b0; // Empty depth

  // DUT signals
  reg [W-1:0] wr_data;
  reg wr_clk, wr_reset_n, wr_en;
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

    // Test writing to FIFO
    test_write_fifo();

    // Test full condition
    test_full_condition();

    // Test reading from FIFO
    test_read_fifo();

    // Test empty condition
    test_empty_condition();

    // Test almost full condition
    test_almost_full_condition();

    // Test almost empty condition
    test_almost_empty_condition();

    // Finish simulation
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to write data to FIFO
  task test_write_fifo();
    integer i;
    for (i = 0; i < DP; i++) begin
      @(posedge wr_clk);
      wr_data = i;
      wr_en = 1;
      @(posedge wr_clk);
      wr_en = 0;
      if (full) begin
        $fatal(1, "FAIL: FIFO should not be full after writing %0d", i);
      end
    end
  endtask

  // Task to test full condition
  task test_full_condition();
    integer i;
    // Fill the FIFO to its capacity
    for (i = 0; i < DP; i++) begin
      @(posedge wr_clk);
      wr_data = i;
      wr_en = 1;
      @(posedge wr_clk);
      wr_en = 0;
      if (full) begin
        $fatal(1, "FAIL: FIFO should not be full after writing %0d", i);
      end
    end
    // Check if FIFO is full
    @(posedge wr_clk);
    wr_en = 1; // Attempt to write when full
    wr_data = DP; // Dummy data
    @(posedge wr_clk);
    wr_en = 0;
    if (!full) begin
      $fatal(1, "FAIL: FIFO should be full after writing %0d", DP);
    end
  endtask

  // Task to read data from FIFO
  task test_read_fifo();
    integer i;
    for (i = 0; i < DP; i++) begin
      @(posedge rd_clk);
      if (empty) begin
        $fatal(1, "FAIL: FIFO should not be empty before reading %0d", i);
      end
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;
      if (rd_data !== i) begin
        $fatal(1, "FAIL: Expected %0d, got %0d", i, rd_data);
      end
    end
  endtask

  // Task to test empty condition
  task test_empty_condition();
    @(posedge rd_clk);
    rd_en = 1;
    @(posedge rd_clk);
    if (!empty) begin
      $fatal(1, "FAIL: FIFO should be empty after reading");
    end
    rd_en = 0;
  endtask

  // Task to test almost full condition
  task test_almost_full_condition();
    integer i;
    for (i = 0; i < DP-1; i++) begin
      @(posedge wr_clk);
      wr_data = i;
      wr_en = 1;
      @(posedge wr_clk);
      wr_en = 0;
    end
    @(posedge wr_clk);
    if (!afull) begin
      $fatal(1, "FAIL: FIFO should be almost full");
    end
  endtask

  // Task to test almost empty condition
  task test_almost_empty_condition();
    integer i;
    for (i = 0; i < DP-1; i++) begin
      @(posedge rd_clk);
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;
    end
    @(posedge rd_clk);
    if (!aempty) begin
      $fatal(1, "FAIL: FIFO should be almost empty");
    end
  endtask

endmodule
