module tb_REQ_INDEPENDENT_OPERATION;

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

  // Task to write data to FIFO
  task write_fifo(logic [W-1:0] data);
    begin
      @(posedge wr_clk);
      wr_en = 1;
      wr_data = data;
      write_count++;
      @(posedge wr_clk);
      wr_en = 0;
      wr_data = '0; // Clear data
    end
  endtask

  // Task to read data from FIFO
  task read_fifo();
    begin
      @(posedge rd_clk);
      rd_en = 1;
      @(posedge rd_clk);
      rd_en = 0;
    end
  endtask

  // Check FIFO status
  task check_fifo_status();
    begin
      // Check full condition
      if (write_count >= DP && !full) begin
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be full");
      end
      // Check empty condition
      if (read_count == write_count && !empty) begin
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty");
      end
      // Check almost full condition
      if (write_count >= (DP - 1) && !afull) begin
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be almost full");
      end
      // Check almost empty condition
      if (read_count >= (DP - 1) && !aempty) begin
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be almost empty");
      end
    end
  endtask

  // Main test procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    rd_en = 0;
    wr_data = '0;

    // Write data to FIFO
    for (i = 0; i < DP; i++) begin
      write_fifo(i);
      expected_data[i] = i; // Store expected data
      #10; // Allow time for FIFO to update
      check_fifo_status();
    end

    // Read data from FIFO
    for (i = 0; i < DP; i++) begin
      read_fifo();
      #10; // Allow time for FIFO to update
      if (rd_data !== expected_data[i]) begin
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d", expected_data[i], rd_data);
      end
      read_count++;
      check_fifo_status();
    end

    // Final checks
    if (write_count != read_count) begin
      $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write and read counts do not match");
    end

    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    $finish;
  end

endmodule
