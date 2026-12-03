module tb_raminfr;
  // Parameters matching DUT defaults
  parameter ADDR_WIDTH = 4;
  parameter DATA_WIDTH = 8;
  parameter DEPTH = 16;
  
  // DUT signals
  logic clk;
  logic we;
  logic [ADDR_WIDTH-1:0] a;
  logic [ADDR_WIDTH-1:0] dpra;
  logic [DATA_WIDTH-1:0] di;
  logic [DATA_WIDTH-1:0] dpo;
  
  // Testbench control
  int error_count = 0;
  
  // DUT instantiation
  raminfr #(
    .addr_width(ADDR_WIDTH),
    .data_width(DATA_WIDTH),
    .depth(DEPTH)
  ) dut (
    .clk(clk),
    .we(we),
    .a(a),
    .dpra(dpra),
    .di(di),
    .dpo(dpo)
  );
  
  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end
  
  // Task to write data
  task write_data(
    input [ADDR_WIDTH-1:0] addr,
    input [DATA_WIDTH-1:0] data
  );
    begin
      @(negedge clk);
      we = 1;
      a = addr;
      di = data;
      @(posedge clk);
      #1;
      we = 0;
    end
  endtask
  
  // Task to check read data
  task check_read(
    input [ADDR_WIDTH-1:0] addr,
    input [DATA_WIDTH-1:0] expected,
    input string test_name
  );
    begin
      dpra = addr;
      #1; // Allow combinational read to settle
      if (dpo !== expected) begin
        $fatal(1, "FAIL [%s]: Read at addr %0d expected %0d, got %0d", 
               test_name, addr, expected, dpo);
      end
    end
  endtask
  
  // Task to check write disabled behavior
  task check_write_disabled(
    input [ADDR_WIDTH-1:0] addr,
    input [DATA_WIDTH-1:0] data,
    input [DATA_WIDTH-1:0] expected,
    input string test_name
  );
    begin
      @(negedge clk);
      we = 0;
      a = addr;
      di = data;
      @(posedge clk);
      #1;
      we = 0;
      check_read(addr, expected, test_name);
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    we = 0;
    a = 0;
    dpra = 0;
    di = 0;
    
    // Wait for reset/initialization
    @(negedge clk);
    
    // ============================================
    // [REQ_WRITE_OPERATION] Write operations
    // ============================================
    
    // Write to first address
    write_data(0, 8'hA5);
    check_read(0, 8'hA5, "REQ_WRITE_OPERATION write_first_address");
    
    // Write to last address
    write_data(DEPTH-1, 8'h5A);
    check_read(DEPTH-1, 8'h5A, "REQ_WRITE_OPERATION write_last_address");
    
    // Write zero data
    write_data(1, 8'h00);
    check_read(1, 8'h00, "REQ_WRITE_OPERATION write_zero_data");
    
    // Write non-zero data
    write_data(2, 8'hFF);
    check_read(2, 8'hFF, "REQ_WRITE_OPERATION write_nonzero_data");
    
    // ============================================
    // [REQ_READ_OPERATION] Read operations
    // ============================================
    
    // Read first address (already written)
    check_read(0, 8'hA5, "REQ_READ_OPERATION read_first_address");
    
    // Read last address (already written)
    check_read(DEPTH-1, 8'h5A, "REQ_READ_OPERATION read_last_address");
    
    // Read zero data (already written)
    check_read(1, 8'h00, "REQ_READ_OPERATION read_zero_data");
    
    // Read non-zero data (already written)
    check_read(2, 8'hFF, "REQ_READ_OPERATION read_nonzero_data");
    
    // ============================================
    // [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write
    // ============================================
    
    // Write to first address while reading last address
    write_data(0, 8'h11);
    check_read(DEPTH-1, 8'h5A, "REQ_READ_WRITE_INDEPENDENCE write_first_read_last");
    
    // Write to last address while reading first address
    write_data(DEPTH-1, 8'h22);
    check_read(0, 8'h11, "REQ_READ_WRITE_INDEPENDENCE write_last_read_first");
    
    // ============================================
    // [REQ_WRITE_DISABLED] Write disabled behavior
    // ============================================
    
    // Disabled write with zero data
    check_write_disabled(3, 8'h00, 8'hXX, "REQ_WRITE_DISABLED disabled_zero_data");
    
    // Disabled write with non-zero data
    check_write_disabled(4, 8'hFF, 8'hXX, "REQ_WRITE_DISABLED disabled_nonzero_data");
    
    // ============================================
    // [REQ_READ_ADDRESS_CHANGE] Read address changes
    // ============================================
    
    // Test read address changes with clock low
    dpra = 0;
    #1;
    if (dpo !== 8'h11) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_first_clock_low expected %0d, got %0d", 8'h11, dpo);
    end
    
    dpra = DEPTH-1;
    #1;
    if (dpo !== 8'h22) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_last_clock_low expected %0d, got %0d", 8'h22, dpo);
    end
    
    // Test read address changes with clock high
    @(posedge clk);
    #1;
    dpra = 0;
    #1;
    if (dpo !== 8'h11) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_first_clock_high expected %0d, got %0d", 8'h11, dpo);
    end
    
    dpra = DEPTH-1;
    #1;
    if (dpo !== 8'h22) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_last_clock_high expected %0d, got %0d", 8'h22, dpo);
    end
    
    // ============================================
    // Additional edge cases
    // ============================================
    
    // Test writing to all addresses with different data
    for (int i = 0; i < DEPTH; i++) begin
      write_data(i, i[7:0]);
      check_read(i, i[7:0], "REQ_WRITE_OPERATION write_all_addresses");
    end
    
    // Test reading all addresses
    for (int i = 0; i < DEPTH; i++) begin
      check_read(i, i[7:0], "REQ_READ_OPERATION read_all_addresses");
    end
    
    // Test simultaneous read/write at different addresses
    for (int i = 0; i < DEPTH; i++) begin
      int read_addr = (i + 1) % DEPTH;
      write_data(i, ~i[7:0]);
      check_read(read_addr, read_addr[7:0], "REQ_READ_WRITE_INDEPENDENCE simultaneous_ops");
    end
    
    // Test write disabled with existing data
    write_data(5, 8'h33);
    check_write_disabled(5, 8'h44, 8'h33, "REQ_WRITE_DISABLED disabled_existing_data");
    
    // Test read address change during write operation
    @(negedge clk);
    we = 1;
    a = 6;
    di = 8'h66;
    dpra = 5;
    @(posedge clk);
    #1;
    we = 0;
    if (dpo !== 8'h33) begin
      $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE]: Read during write expected %0d, got %0d", 8'h33, dpo);
    end
    check_read(6, 8'h66, "REQ_WRITE_OPERATION write_during_read");
    
    // Test rapid address changes
    dpra = 0;
    #1;
    dpra = 1;
    #1;
    dpra = 2;
    #1;
    if (dpo !== 8'hFE) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: rapid_address_change expected %0d, got %0d", 8'hFE, dpo);
    end
    
    // Test boundary conditions
    write_data(0, 8'h00);
    write_data(DEPTH-1, 8'hFF);
    check_read(0, 8'h00, "REQ_WRITE_OPERATION boundary_write_first");
    check_read(DEPTH-1, 8'hFF, "REQ_WRITE_OPERATION boundary_write_last");
    
    // Test write with all ones and zeros
    write_data(7, 8'hFF);
    write_data(8, 8'h00);
    check_read(7, 8'hFF, "REQ_WRITE_OPERATION write_all_ones");
    check_read(8, 8'h00, "REQ_WRITE_OPERATION write_all_zeros");
    
    // Test read after multiple writes to same address
    write_data(9, 8'h11);
    write_data(9, 8'h22);
    write_data(9, 8'h33);
    check_read(9, 8'h33, "REQ_WRITE_OPERATION multiple_writes_same_addr");
    
    // Test write disabled with clock high
    @(posedge clk);
    #1;
    we = 0;
    a = 10;
    di = 8'hAA;
    @(posedge clk);
    #1;
    check_read(10, 8'hXX, "REQ_WRITE_DISABLED disabled_clock_high");
    
    // Test read address change with clock high and write enabled
    @(negedge clk);
    we = 1;
    a = 11;
    di = 8'hBB;
    dpra = 9;
    @(posedge clk);
    #1;
    we = 0;
    if (dpo !== 8'h33) begin
      $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE]: read_during_write_high expected %0d, got %0d", 8'h33, dpo);
    end
    check_read(11, 8'hBB, "REQ_WRITE_OPERATION write_high_read_other");
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: Testbench timeout - simulation did not complete");
  end
  
endmodule
