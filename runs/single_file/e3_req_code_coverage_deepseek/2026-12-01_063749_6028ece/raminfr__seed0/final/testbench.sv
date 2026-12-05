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
  
  // Testbench local variables
  logic [DATA_WIDTH-1:0] expected_mem [DEPTH];
  logic [DATA_WIDTH-1:0] expected_dpo;
  int test_count;
  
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
  
  // Initialize testbench
  initial begin
    // Initialize signals
    we = 0;
    a = 0;
    dpra = 0;
    di = 0;
    test_count = 0;
    
    // Initialize expected memory to unknown
    for (int i = 0; i < DEPTH; i++) begin
      expected_mem[i] = 'x;
    end
    
    // Wait for reset/initialization
    @(negedge clk);
    
    // Run all tests
    run_write_tests();
    run_read_tests();
    run_independence_tests();
    run_write_disabled_tests();
    run_read_address_change_tests();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end
  
  // Task: Write data to memory
  task automatic write_mem(
    input [ADDR_WIDTH-1:0] addr,
    input [DATA_WIDTH-1:0] data
  );
    begin
      @(negedge clk);
      we = 1;
      a = addr;
      di = data;
      @(posedge clk);
      @(negedge clk);
      we = 0;
      expected_mem[addr] = data;
      test_count++;
    end
  endtask
  
  // Task: Check read output
  task automatic check_read(
    input [ADDR_WIDTH-1:0] addr,
    input [DATA_WIDTH-1:0] expected_data,
    input string test_name
  );
    begin
      dpra = addr;
      #1; // Small delay for combinational logic
      if (dpo !== expected_data) begin
        $fatal(1, "FAIL [%s]: Read mismatch at addr=%0d, expected=%0h, got=%0h", 
               test_name, addr, expected_data, dpo);
      end
      test_count++;
    end
  endtask
  
  // Task: Write and verify
  task automatic write_and_verify(
    input [ADDR_WIDTH-1:0] addr,
    input [DATA_WIDTH-1:0] data,
    input string test_name
  );
    begin
      write_mem(addr, data);
      check_read(addr, data, test_name);
    end
  endtask
  
  // Test: Write operations
  task automatic run_write_tests();
    begin
      $display("Running write operation tests...");
      
      // [REQ_WRITE_OPERATION] write_first_address
      write_and_verify(0, 8'hA5, "REQ_WRITE_OPERATION write_first_address");
      
      // [REQ_WRITE_OPERATION] write_last_address
      write_and_verify(DEPTH-1, 8'h5A, "REQ_WRITE_OPERATION write_last_address");
      
      // [REQ_WRITE_OPERATION] write_zero_data
      write_and_verify(1, 8'h00, "REQ_WRITE_OPERATION write_zero_data");
      
      // [REQ_WRITE_OPERATION] write_nonzero_data
      write_and_verify(2, 8'hFF, "REQ_WRITE_OPERATION write_nonzero_data");
      
      $display("Write operation tests completed.");
    end
  endtask
  
  // Test: Read operations
  task automatic run_read_tests();
    begin
      $display("Running read operation tests...");
      
      // Setup known data
      write_mem(0, 8'h11);
      write_mem(DEPTH-1, 8'h22);
      write_mem(3, 8'h00);
      write_mem(4, 8'h33);
      
      // [REQ_READ_OPERATION] read_first_address
      check_read(0, 8'h11, "REQ_READ_OPERATION read_first_address");
      
      // [REQ_READ_OPERATION] read_last_address
      check_read(DEPTH-1, 8'h22, "REQ_READ_OPERATION read_last_address");
      
      // [REQ_READ_OPERATION] read_zero_data
      check_read(3, 8'h00, "REQ_READ_OPERATION read_zero_data");
      
      // [REQ_READ_OPERATION] read_nonzero_data
      check_read(4, 8'h33, "REQ_READ_OPERATION read_nonzero_data");
      
      $display("Read operation tests completed.");
    end
  endtask
  
  // Test: Read and write independence
  task automatic run_independence_tests();
    begin
      $display("Running read/write independence tests...");
      
      // [REQ_READ_WRITE_INDEPENDENCE] write_first_read_last
      // Setup: write to address 0, read from last address
      write_mem(0, 8'hAA);
      write_mem(DEPTH-1, 8'hBB);
      
      // Perform write to address 0 while reading from last address
      @(negedge clk);
      we = 1;
      a = 0;
      di = 8'hCC;
      dpra = DEPTH-1;
      #1;
      if (dpo !== 8'hBB) begin
        $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE write_first_read_last]: Read during write mismatch");
      end
      @(posedge clk);
      @(negedge clk);
      we = 0;
      expected_mem[0] = 8'hCC;
      
      // Verify write took effect
      check_read(0, 8'hCC, "REQ_READ_WRITE_INDEPENDENCE write_first_read_last verify");
      
      // [REQ_READ_WRITE_INDEPENDENCE] write_last_read_first
      // Setup: write to last address, read from first address
      write_mem(DEPTH-1, 8'hDD);
      write_mem(0, 8'hEE);
      
      // Perform write to last address while reading from first address
      @(negedge clk);
      we = 1;
      a = DEPTH-1;
      di = 8'hFF;
      dpra = 0;
      #1;
      if (dpo !== 8'hEE) begin
        $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE write_last_read_first]: Read during write mismatch");
      end
      @(posedge clk);
      @(negedge clk);
      we = 0;
      expected_mem[DEPTH-1] = 8'hFF;
      
      // Verify write took effect
      check_read(DEPTH-1, 8'hFF, "REQ_READ_WRITE_INDEPENDENCE write_last_read_first verify");
      
      $display("Read/write independence tests completed.");
    end
  endtask
  
  // Test: Write disabled
  task automatic run_write_disabled_tests();
    begin
      $display("Running write disabled tests...");
      
      // Setup known data
      write_mem(5, 8'h12);
      write_mem(6, 8'h34);
      
      // [REQ_WRITE_DISABLED] disabled_zero_data
      // Try to write zero data with we=0
      @(negedge clk);
      we = 0;
      a = 5;
      di = 8'h00;
      @(posedge clk);
      @(negedge clk);
      
      // Verify memory unchanged
      check_read(5, 8'h12, "REQ_WRITE_DISABLED disabled_zero_data");
      
      // [REQ_WRITE_DISABLED] disabled_nonzero_data
      // Try to write nonzero data with we=0
      @(negedge clk);
      we = 0;
      a = 6;
      di = 8'hFF;
      @(posedge clk);
      @(negedge clk);
      
      // Verify memory unchanged
      check_read(6, 8'h34, "REQ_WRITE_DISABLED disabled_nonzero_data");
      
      $display("Write disabled tests completed.");
    end
  endtask
  
  // Test: Read address change
  task automatic run_read_address_change_tests();
    begin
      $display("Running read address change tests...");
      
      // Setup known data
      write_mem(0, 8'h01);
      write_mem(DEPTH-1, 8'h02);
      
      // [REQ_READ_ADDRESS_CHANGE] read_first_clock_low
      // Change address while clock is low
      @(negedge clk);
      dpra = 0;
      #1;
      if (dpo !== 8'h01) begin
        $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE read_first_clock_low]: Read mismatch");
      end
      
      // [REQ_READ_ADDRESS_CHANGE] read_last_clock_low
      @(negedge clk);
      dpra = DEPTH-1;
      #1;
      if (dpo !== 8'h02) begin
        $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE read_last_clock_low]: Read mismatch");
      end
      
      // [REQ_READ_ADDRESS_CHANGE] read_first_clock_high
      // Change address while clock is high
      @(posedge clk);
      #1;
      dpra = 0;
      #1;
      if (dpo !== 8'h01) begin
        $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE read_first_clock_high]: Read mismatch");
      end
      
      // [REQ_READ_ADDRESS_CHANGE] read_last_clock_high
      @(posedge clk);
      #1;
      dpra = DEPTH-1;
      #1;
      if (dpo !== 8'h02) begin
        $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE read_last_clock_high]: Read mismatch");
      end
      
      $display("Read address change tests completed.");
    end
  endtask
  
endmodule
