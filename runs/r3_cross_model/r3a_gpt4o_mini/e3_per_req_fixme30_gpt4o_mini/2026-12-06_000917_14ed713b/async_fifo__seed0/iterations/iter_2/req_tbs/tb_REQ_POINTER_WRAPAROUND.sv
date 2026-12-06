module tb_REQ_POINTER_WRAPAROUND;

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
    $finish;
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at index %0d: expected %0d, got %0d", i, expected_data[i], read_data);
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should not accept more data when full");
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
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch at wraparound index %0d: expected %0d, got %0d", i, expected_data[i], read_data);
      end
      read_count++;
      check_full_empty(write_count, read_count);
    end
  endtask

  // Task to check full and empty conditions
  task check_full_empty(input logic [3:0] write_count, input logic [3:0] read_count);
    if (write_count == DP && !full) begin
      $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be full after writing %0d items", write_count);
    end
    if (read_count == DP && !empty) begin
      $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading %0d items", read_count);
    end
  endtask

endmodule
