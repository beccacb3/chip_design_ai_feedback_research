module tb_REQ_WRITE;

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

  // Clock generation for write clock
  initial begin
    wr_clk = 0;
    forever #5 wr_clk = ~wr_clk; // 10 time units period
  end

  // Clock generation for read clock
  initial begin
    rd_clk = 0;
    forever #7 rd_clk = ~rd_clk; // 14 time units period
  end

  // Reset generation for write clock
  initial begin
    wr_reset_n = 0;
    #15;
    wr_reset_n = 1;
  end

  // Reset generation for read clock
  initial begin
    rd_reset_n = 0;
    #20;
    rd_reset_n = 1;
  end

  // Task to check FIFO status
  task check_fifo_status(input logic expected_full, input logic expected_empty);
    if (full !== expected_full) 
      $fatal(1, "FAIL: [REQ_WRITE] Expected full: %b, got: %b", expected_full, full);
    if (empty !== expected_empty) 
      $fatal(1, "FAIL: [REQ_WRITE] Expected empty: %b, got: %b", expected_empty, empty);
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    wr_data = 0;
    rd_en = 0;

    // Wait for resets to complete
    @(negedge wr_reset_n);
    @(negedge rd_reset_n);

    // Test write_zero
    wr_en = 1;
    wr_data = 8'h00; // Write zero
    @(posedge wr_clk);
    check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'h00) 
      $fatal(1, "FAIL: [REQ_WRITE] Expected data 0x00, got %h", rd_data);

    // Test write_nonzero
    wr_data = 8'hAB; // Write non-zero
    @(posedge wr_clk);
    check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'hAB) 
      $fatal(1, "FAIL: [REQ_WRITE] Expected data 0xAB, got %h", rd_data);

    // Test write_disabled
    wr_en = 0; // Disable write
    wr_data = 8'hFF; // Attempt to write another value
    @(posedge wr_clk);
    check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'hAB) 
      $fatal(1, "FAIL: [REQ_WRITE] Expected data 0xAB, got %h after disabled write", rd_data);

    // Test write_last_address
    wr_en = 1; // Enable write again
    repeat(DP-1) begin
      wr_data = 8'hCD; // Write another value
      @(posedge wr_clk);
      check_fifo_status(1'b0, 1'b0); // FIFO should not be full or empty
    end
    
    // Write to last address
    @(posedge wr_clk);
    check_fifo_status(1'b1, 1'b0); // FIFO should be full after writing last address

    // Allow read clock to settle
    @(posedge rd_clk);
    if (rd_data !== 8'hCD) 
      $fatal(1, "FAIL: [REQ_WRITE] Expected data 0xCD, got %h", rd_data);

    // If all checks pass
    $display("PASS: [REQ_WRITE]");
    $finish;
  end

endmodule
