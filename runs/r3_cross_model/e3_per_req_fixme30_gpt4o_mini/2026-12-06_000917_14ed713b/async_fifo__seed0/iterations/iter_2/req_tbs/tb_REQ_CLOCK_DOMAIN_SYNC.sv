module tb_REQ_CLOCK_DOMAIN_SYNC;

  // Parameters
  parameter W = 8; // Data width
  parameter DP = 4; // Depth of FIFO

  // DUT Signals
  logic wr_clk, wr_reset_n, wr_en;
  logic [W-1:0] wr_data;
  logic full, afull;
  logic rd_clk, rd_reset_n, rd_en;
  logic empty, aempty;
  logic [W-1:0] rd_data;

  // DUT Instance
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

  // Clock Generation
  initial begin
    wr_clk = 0;
    rd_clk = 0;
    forever begin
      #5 wr_clk = ~wr_clk; // 10 time units period
      #5 rd_clk = ~rd_clk; // 10 time units period
    end
  end

  // Reset Task
  task reset();
    begin
      wr_reset_n = 0;
      rd_reset_n = 0;
      #10;
      wr_reset_n = 1;
      rd_reset_n = 1;
      #10;
    end
  endtask

  // Write Task
  task write_data(input logic [W-1:0] data);
    begin
      wr_en = 1;
      wr_data = data;
      #10; // Wait for one clock cycle
      wr_en = 0;
      #10; // Wait for the FIFO to settle
    end
  endtask

  // Read Task
  task read_data();
    begin
      rd_en = 1;
      #10; // Wait for one clock cycle
      rd_en = 0;
      #10; // Wait for the FIFO to settle
    end
  endtask

  // Check FIFO Status
  task check_fifo_status();
    begin
      if (empty !== 1'b1) 
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading all data.");
      if (full !== 1'b0) 
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after writes.");
    end
  endtask

  // Test Procedure
  initial begin
    // Initialize signals
    wr_en = 0;
    rd_en = 0;
    wr_data = 0;

    // Reset DUT
    reset();

    // Test Synchronization of Pointers
    // Scenario 1: Write and Read Pointer Alignment
    write_data(8'hAA); // Write data
    write_data(8'hBB); // Write data
    read_data(); // Read data
    read_data(); // Read data
    check_fifo_status(); // Check if FIFO is empty

    // Scenario 2: Write Pointer Pending
    write_data(8'hCC); // Write data
    if (full !== 1'b0) 
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after one write.");

    // Scenario 3: Read Pointer Pending
    read_data(); // Read data
    #10; // Wait for FIFO to settle
    check_fifo_status(); // Check if FIFO is empty

    // Scenario 4: Write Pointer Aligned
    write_data(8'hDD); // Write data
    write_data(8'hEE); // Write data
    if (full !== 1'b0) 
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after two writes.");

    // Final Check
    read_data(); // Read data
    read_data(); // Read data
    #10; // Wait for FIFO to settle
    check_fifo_status(); // Check if FIFO is empty

    // If all checks pass
    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    $finish;
  end

endmodule
