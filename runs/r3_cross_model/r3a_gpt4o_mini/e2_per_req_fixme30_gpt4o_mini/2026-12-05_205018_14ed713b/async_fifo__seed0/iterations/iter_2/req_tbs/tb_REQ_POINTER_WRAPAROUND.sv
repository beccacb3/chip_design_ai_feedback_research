module tb_REQ_POINTER_WRAPAROUND;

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
    $finish;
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be full after writing %0d items", write_count);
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be empty after reading %0d items", read_count);
      end
      read_data = rd_data;
      if (read_data !== expected_data[i]) begin
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at index %0d: expected %0d, got %0d", i, expected_data[i], read_data);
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
      $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not be empty after wraparound write");
    end
    read_data = rd_data;
    if (read_data !== expected_data[0]) begin
      $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch after wraparound: expected %0d, got %0d", expected_data[0], read_data);
    end
    rd_en = 0;
  endtask

endmodule
