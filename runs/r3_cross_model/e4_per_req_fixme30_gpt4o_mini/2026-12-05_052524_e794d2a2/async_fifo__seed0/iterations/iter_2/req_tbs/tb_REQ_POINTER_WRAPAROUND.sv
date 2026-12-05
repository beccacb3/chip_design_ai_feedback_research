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
    #15;
    wr_reset_n = 1;
    rd_reset_n = 1;

    // Test writing and reading with wraparound
    test_pointer_wraparound();

    // End simulation
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    $finish;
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after writing DP entries");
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading DP entries");
      end
      // Check read data
      if (rd_data !== expected_data[read_count]) begin
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch: expected %0d, got %0d", expected_data[read_count], rd_data);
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after writing DP entries again");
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading DP entries again");
      end
      // Check read data
      if (rd_data !== expected_data[read_count]) begin
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch on wraparound: expected %0d, got %0d", expected_data[read_count], rd_data);
      end
    end
  endtask

endmodule
