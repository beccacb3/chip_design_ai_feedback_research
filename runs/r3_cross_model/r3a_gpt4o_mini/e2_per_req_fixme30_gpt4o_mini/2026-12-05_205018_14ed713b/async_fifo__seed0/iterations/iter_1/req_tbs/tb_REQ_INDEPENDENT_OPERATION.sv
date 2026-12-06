module tb_REQ_INDEPENDENT_OPERATION;

  // Parameters
  localparam W = 8; // Data width
  localparam DP = 4; // Depth of FIFO

  // DUT signals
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

  // Write only scenario
  task write_only();
    begin
      wr_en = 1;
      for (i = 0; i < DP; i++) begin
        @(posedge wr_clk);
        wr_data = i;
        expected_data[write_count] = i;
        write_count++;
        if (full) begin
          $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be full yet.");
        end
      end
      @(posedge wr_clk);
      wr_en = 0;
    end
  endtask

  // Read only scenario
  task read_only();
    begin
      rd_en = 1;
      for (i = 0; i < DP; i++) begin
        @(posedge rd_clk);
        if (empty) begin
          $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should not be empty yet.");
        end
        if (rd_data !== expected_data[read_count]) begin
          $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d", expected_data[read_count], rd_data);
        end
        read_count++;
      end
      @(posedge rd_clk);
      rd_en = 0;
    end
  endtask

  // Both enabled scenario
  task both_enabled();
    begin
      wr_en = 1;
      rd_en = 1;
      for (i = 0; i < DP; i++) begin
        @(posedge wr_clk);
        wr_data = i;
        expected_data[write_count] = i;
        write_count++;
        if (full) begin
          wr_en = 0; // Stop writing if full
        end
        @(posedge rd_clk);
        if (read_count < write_count) begin
          if (rd_data !== expected_data[read_count]) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d", expected_data[read_count], rd_data);
          end
          read_count++;
        end
      end
      @(posedge wr_clk);
      wr_en = 0;
      @(posedge rd_clk);
      rd_en = 0;
    end
  endtask

  // Both disabled scenario
  task both_disabled();
    begin
      wr_en = 0;
      rd_en = 0;
      @(posedge wr_clk);
      if (!empty) begin
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty when both are disabled.");
      end
      @(posedge rd_clk);
      if (!empty) begin
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO should be empty when both are disabled.");
      end
    end
  endtask

  // Run tests
  initial begin
    // Wait for reset
    @(posedge wr_reset_n);
    @(posedge rd_reset_n);

    // Test scenarios
    write_only();
    read_only();
    both_enabled();
    both_disabled();

    // If all tests pass
    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    $finish;
  end

endmodule
