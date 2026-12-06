module tb_REQ_EMPTY_FLAGS;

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

    // Allow time for the DUT to stabilize after reset
    #10; // Wait for a few clock cycles after reset

    // Test empty and almost empty conditions
    check_empty_conditions();
    
    // Fill the FIFO
    fill_fifo();

    // Check empty and almost empty conditions again
    check_empty_conditions();

    // Read from FIFO
    read_fifo();

    // Final checks
    check_empty_conditions();

    // End simulation
    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end

  // Task to fill the FIFO
  task fill_fifo;
    integer i;
    begin
      for (i = 0; i < DP; i++) begin
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = i;
        if (full) begin
          $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be full while writing.");
        end
      end
      @(posedge wr_clk);
      wr_en = 0; // Stop writing
    end
  endtask

  // Task to read from the FIFO
  task read_fifo;
    begin
      @(posedge rd_clk);
      rd_en = 1;
      while (!empty) begin
        @(posedge rd_clk);
        if (empty) begin
          $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be empty while reading.");
        end
      end
      rd_en = 0; // Stop reading
    end
  endtask

  // Task to check empty and almost empty conditions
  task check_empty_conditions;
    begin
      // Check initial empty condition
      @(posedge rd_clk);
      if (!empty) begin
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be empty after reset.");
      end
      if (!aempty) begin
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be almost empty after reset.");
      end

      // Check after filling FIFO
      @(posedge rd_clk);
      if (empty) begin
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be empty after filling.");
      end
      if (aempty) begin
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should not be almost empty after filling.");
      end

      // Check after reading FIFO
      @(posedge rd_clk);
      if (!empty) begin
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be empty after reading all data.");
      end
      if (!aempty) begin
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] FIFO should be almost empty after reading all data.");
      end
    end
  endtask

endmodule
