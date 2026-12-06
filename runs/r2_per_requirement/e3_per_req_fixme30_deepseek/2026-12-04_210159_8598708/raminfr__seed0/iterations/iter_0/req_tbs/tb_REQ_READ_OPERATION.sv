module tb_REQ_READ_OPERATION;
  // DUT interface
  logic clk;
  logic we;
  logic [3:0] a;
  logic [3:0] dpra;
  logic [7:0] di;
  logic [7:0] dpo;
  
  // Testbench constants
  localparam ADDR_WIDTH = 4;
  localparam DATA_WIDTH = 8;
  localparam DEPTH = 16;
  
  // DUT instantiation
  raminfr dut (
    .clk(clk),
    .we(we),
    .a(a),
    .dpra(dpra),
    .di(di),
    .dpo(dpo)
  );
  
  // Testbench variables
  logic [DATA_WIDTH-1:0] expected_data;
  logic [ADDR_WIDTH-1:0] test_addr;
  int error_count;
  
  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;
  
  // Task to write data to DUT
  task write_data(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
    begin
      @(negedge clk);
      we = 1;
      a = addr;
      di = data;
      @(posedge clk);
      @(negedge clk);
      we = 0;
    end
  endtask
  
  // Task to check read operation
  task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
    begin
      @(negedge clk);
      dpra = addr;
      #1; // Small delay to allow combinational output to settle
      if (dpo !== expected) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Read mismatch at address %0d: expected %0d, got %0d", 
                addr, expected, dpo);
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    we = 0;
    a = 0;
    dpra = 0;
    di = 0;
    error_count = 0;
    
    // Wait for initial clock edges
    @(posedge clk);
    @(negedge clk);
    
    // Test 1: read_first_address
    // Write known data to address 0
    write_data(0, 8'hA5);
    // Read from address 0
    check_read(0, 8'hA5);
    $display("INFO: [REQ_READ_OPERATION] read_first_address check passed");
    
    // Test 2: read_last_address
    // Write known data to last address (15)
    write_data(15, 8'h3C);
    // Read from last address
    check_read(15, 8'h3C);
    $display("INFO: [REQ_READ_OPERATION] read_last_address check passed");
    
    // Test 3: read_zero_data
    // Write zero data to address 5
    write_data(5, 8'h00);
    // Read from address 5
    check_read(5, 8'h00);
    $display("INFO: [REQ_READ_OPERATION] read_zero_data check passed");
    
    // Test 4: read_nonzero_data
    // Write non-zero data to address 7
    write_data(7, 8'hFF);
    // Read from address 7
    check_read(7, 8'hFF);
    $display("INFO: [REQ_READ_OPERATION] read_nonzero_data check passed");
    
    // Additional verification: continuous availability
    // Write data to address 3, then read multiple times without changing dpra
    write_data(3, 8'h55);
    check_read(3, 8'h55);
    check_read(3, 8'h55);
    check_read(3, 8'h55);
    $display("INFO: [REQ_READ_OPERATION] continuous read check passed");
    
    // Verify read independence from write operations
    // Write to address 1 while reading from address 3
    @(negedge clk);
    we = 1;
    a = 1;
    di = 8'h11;
    dpra = 3;
    @(posedge clk);
    #1;
    if (dpo !== 8'h55) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] Read not independent of write operation");
    end
    @(negedge clk);
    we = 0;
    $display("INFO: [REQ_READ_OPERATION] read/write independence check passed");
    
    // Verify read is asynchronous (no clock edge needed)
    // Change dpra and check output without waiting for clock
    @(negedge clk);
    dpra = 7;
    #1;
    if (dpo !== 8'hFF) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed for address 7");
    end
    $display("INFO: [REQ_READ_OPERATION] asynchronous read check passed");
    
    // Verify all addresses can be read after initialization
    // Write unique data to all addresses
    for (int i = 0; i < DEPTH; i++) begin
      write_data(i, i[7:0]);
    end
    
    // Read back all addresses and verify
    for (int i = 0; i < DEPTH; i++) begin
      check_read(i, i[7:0]);
    end
    $display("INFO: [REQ_READ_OPERATION] full memory read-back check passed");
    
    // Final verification: read first and last addresses again
    check_read(0, 8'h00);
    check_read(15, 8'h0F);
    
    // All checks passed
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout");
  end

endmodule
