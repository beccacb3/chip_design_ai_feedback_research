module tb_REQ_READ_OPERATION;
  // DUT parameters
  localparam ADDR_WIDTH = 4;
  localparam DATA_WIDTH = 8;
  localparam DEPTH = 16;
  
  // Testbench signals
  reg clk;
  reg we;
  reg [ADDR_WIDTH-1:0] a;
  reg [ADDR_WIDTH-1:0] dpra;
  reg [DATA_WIDTH-1:0] di;
  wire [DATA_WIDTH-1:0] dpo;
  
  // Expected memory model
  reg [DATA_WIDTH-1:0] mem_model [0:DEPTH-1];
  reg [DATA_WIDTH-1:0] expected_data;
  
  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;
  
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
  
  // Task to write data to memory
  task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
    begin
      @(negedge clk);
      we = 1'b1;
      a = addr;
      di = data;
      @(posedge clk);
      #1;
      we = 1'b0;
      mem_model[addr] = data;
    end
  endtask
  
  // Task to check read operation
  task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
    begin
      @(negedge clk);
      dpra = addr;
      #1; // Allow combinational read to settle
      if (dpo !== expected) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Read mismatch at address %0d: expected %0d, got %0d", 
               addr, expected, dpo);
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    integer i;
    
    // Initialize signals
    we = 1'b0;
    a = 0;
    dpra = 0;
    di = 0;
    
    // Initialize memory model
    for (i = 0; i < DEPTH; i = i + 1) begin
      mem_model[i] = 0;
    end
    
    // Wait for initialization
    #20;
    
    // Test 1: read_first_address (address 0)
    // Write known data to address 0
    write_mem(0, 8'hA5);
    // Read from address 0
    check_read(0, 8'hA5);
    
    // Test 2: read_last_address (address DEPTH-1)
    // Write known data to last address
    write_mem(DEPTH-1, 8'h5A);
    // Read from last address
    check_read(DEPTH-1, 8'h5A);
    
    // Test 3: read_zero_data
    // Write zero data to address 5
    write_mem(5, 8'h00);
    // Read zero data
    check_read(5, 8'h00);
    
    // Test 4: read_nonzero_data
    // Write non-zero data to address 10
    write_mem(10, 8'hFF);
    // Read non-zero data
    check_read(10, 8'hFF);
    
    // Additional verification: write and read multiple addresses
    write_mem(1, 8'h11);
    write_mem(2, 8'h22);
    write_mem(3, 8'h33);
    write_mem(4, 8'h44);
    
    // Read back and verify all written addresses
    check_read(1, 8'h11);
    check_read(2, 8'h22);
    check_read(3, 8'h33);
    check_read(4, 8'h44);
    
    // Verify read is continuous (asynchronous) - check without clock edge
    // Set dpra and check output immediately
    @(negedge clk);
    dpra = 0;
    #1;
    if (dpo !== 8'hA5) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] Continuous read failed at address 0: expected %0d, got %0d", 
             8'hA5, dpo);
    end
    
    // Change dpra and verify immediate update
    dpra = DEPTH-1;
    #1;
    if (dpo !== 8'h5A) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] Continuous read failed at address %0d: expected %0d, got %0d", 
             DEPTH-1, 8'h5A, dpo);
    end
    
    // Verify read during write operation (simultaneous read/write)
    // Write to address 7 while reading from address 10
    @(negedge clk);
    we = 1'b1;
    a = 7;
    di = 8'h77;
    dpra = 10;
    #1;
    // Read should still show old data at address 10
    if (dpo !== 8'hFF) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] Read during write failed: expected %0d, got %0d", 
             8'hFF, dpo);
    end
    @(posedge clk);
    #1;
    we = 1'b0;
    mem_model[7] = 8'h77;
    
    // Verify new data at address 7 after write
    check_read(7, 8'h77);
    
    // Verify all written addresses match model
    // Only check addresses that were explicitly written
    check_read(0, mem_model[0]);
    check_read(1, mem_model[1]);
    check_read(2, mem_model[2]);
    check_read(3, mem_model[3]);
    check_read(4, mem_model[4]);
    check_read(5, mem_model[5]);
    check_read(7, mem_model[7]);
    check_read(10, mem_model[10]);
    check_read(DEPTH-1, mem_model[DEPTH-1]);
    
    // Test complete
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end
  
endmodule
