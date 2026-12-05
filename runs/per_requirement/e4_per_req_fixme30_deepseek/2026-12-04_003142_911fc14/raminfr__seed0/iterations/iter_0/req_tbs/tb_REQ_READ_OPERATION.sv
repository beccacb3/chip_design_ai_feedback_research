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
  
  // Task to write data to memory
  task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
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
  
  // Task to check read output
  task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected, input string scenario);
    begin
      dpra = addr;
      #1; // Allow combinational read to settle
      if (dpo !== expected) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: dpo = %0h, expected %0h at address %0h", 
               scenario, dpo, expected, addr);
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
    
    // Wait for reset/initialization
    @(negedge clk);
    
    // Test 1: read_first_address
    // Write known data to address 0
    write_mem(4'h0, 8'hA5);
    // Read from address 0
    check_read(4'h0, 8'hA5, "read_first_address");
    
    // Test 2: read_last_address
    // Write known data to last address (15)
    write_mem(4'hF, 8'h3C);
    // Read from last address
    check_read(4'hF, 8'h3C, "read_last_address");
    
    // Test 3: read_zero_data
    // Write zero data to address 5
    write_mem(4'h5, 8'h00);
    // Read from address 5
    check_read(4'h5, 8'h00, "read_zero_data");
    
    // Test 4: read_nonzero_data
    // Write non-zero data to address 7
    write_mem(4'h7, 8'hFF);
    // Read from address 7
    check_read(4'h7, 8'hFF, "read_nonzero_data");
    
    // Additional verification: continuous availability
    // Write data to address 3, then read multiple times
    write_mem(4'h3, 8'h55);
    check_read(4'h3, 8'h55, "continuous_read_1");
    check_read(4'h3, 8'h55, "continuous_read_2");
    check_read(4'h3, 8'h55, "continuous_read_3");
    
    // Verify read is independent of write enable
    we = 0;
    dpra = 4'h3;
    #1;
    if (dpo !== 8'h55) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] read independent of we: dpo = %0h, expected %0h", dpo, 8'h55);
    end
    
    // Verify read is asynchronous (no clock edge needed)
    dpra = 4'h0;
    #1;
    if (dpo !== 8'hA5) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] asynchronous read: dpo = %0h, expected %0h", dpo, 8'hA5);
    end
    
    // Verify read from different addresses simultaneously
    // Write to address 2 while reading from address 0
    @(negedge clk);
    we = 1;
    a = 4'h2;
    di = 8'h11;
    dpra = 4'h0;
    @(posedge clk);
    #1;
    we = 0;
    if (dpo !== 8'hA5) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] simultaneous read/write: dpo = %0h, expected %0h", dpo, 8'hA5);
    end
    
    // Verify the write to address 2 was successful
    check_read(4'h2, 8'h11, "write_during_read");
    
    // Test all addresses with different data patterns
    for (int i = 0; i < DEPTH; i++) begin
      write_mem(i[ADDR_WIDTH-1:0], i[7:0]);
    end
    
    // Read back all addresses
    for (int i = 0; i < DEPTH; i++) begin
      check_read(i[ADDR_WIDTH-1:0], i[7:0], $sformatf("address_%0d", i));
    end
    
    // Test boundary conditions
    // Write to address 0 and 15 with different data
    write_mem(4'h0, 8'h01);
    write_mem(4'hF, 8'hFE);
    check_read(4'h0, 8'h01, "boundary_addr_0");
    check_read(4'hF, 8'hFE, "boundary_addr_15");
    
    // Test data width boundaries
    write_mem(4'h1, 8'h00);
    check_read(4'h1, 8'h00, "data_min");
    write_mem(4'h2, 8'hFF);
    check_read(4'h2, 8'hFF, "data_max");
    
    // Test random address access
    write_mem(4'hA, 8'h5A);
    check_read(4'hA, 8'h5A, "random_addr");
    
    // Final check: ensure all previous data still readable
    check_read(4'h0, 8'h01, "final_check_addr_0");
    check_read(4'hF, 8'hFE, "final_check_addr_15");
    check_read(4'h5, 8'h00, "final_check_addr_5");
    check_read(4'h7, 8'hFF, "final_check_addr_7");
    
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] Test timeout");
  end
  
endmodule
