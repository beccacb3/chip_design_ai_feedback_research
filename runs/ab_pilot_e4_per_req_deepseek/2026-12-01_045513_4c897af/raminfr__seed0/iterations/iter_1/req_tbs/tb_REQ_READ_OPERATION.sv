`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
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
  logic [DATA_WIDTH-1:0] mem_ref [DEPTH];
  logic [DATA_WIDTH-1:0] expected_data;
  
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
  
  // Clock generation - 10ns period
  initial clk = 0;
  always #5 clk = ~clk;
  
  // Task to perform a write operation
  task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
    begin
      @(negedge clk);
      we = 1'b1;
      a = addr;
      di = data;
      @(posedge clk);
      #1;
      we = 1'b0;
      mem_ref[addr] = data;
    end
  endtask
  
  // Task to check read operation
  task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
    begin
      dpra = addr;
      #1; // Small delay for combinational read to settle
      if (dpo !== expected) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Read mismatch at address %0d: expected %0d, got %0d", 
               addr, expected, dpo);
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    we = 1'b0;
    a = 0;
    dpra = 0;
    di = 0;
    
    // Initialize reference memory with unknown values
    for (int i = 0; i < DEPTH; i++) begin
      mem_ref[i] = 'x;
    end
    
    // Wait for initialization
    @(negedge clk);
    
    // Test 1: read_first_address
    // Write known data to address 0
    write_mem(0, 8'hA5);
    // Read from address 0
    check_read(0, 8'hA5);
    $display("INFO: [REQ_READ_OPERATION] read_first_address passed");
    
    // Test 2: read_last_address
    // Write known data to last address (DEPTH-1)
    write_mem(DEPTH-1, 8'h5A);
    // Read from last address
    check_read(DEPTH-1, 8'h5A);
    $display("INFO: [REQ_READ_OPERATION] read_last_address passed");
    
    // Test 3: read_zero_data
    // Write zero data to a middle address
    write_mem(8, 8'h00);
    // Read zero data
    check_read(8, 8'h00);
    $display("INFO: [REQ_READ_OPERATION] read_zero_data passed");
    
    // Test 4: read_nonzero_data
    // Write non-zero data to another address
    write_mem(12, 8'hFF);
    // Read non-zero data
    check_read(12, 8'hFF);
    $display("INFO: [REQ_READ_OPERATION] read_nonzero_data passed");
    
    // Additional verification: continuous availability
    // Write multiple values and verify reads are stable
    write_mem(1, 8'h11);
    write_mem(2, 8'h22);
    write_mem(3, 8'h33);
    
    // Verify all written values are readable
    check_read(1, 8'h11);
    check_read(2, 8'h22);
    check_read(3, 8'h33);
    
    // Verify read is independent of write enable
    // Set we low and verify read still works
    we = 1'b0;
    check_read(0, 8'hA5);
    check_read(DEPTH-1, 8'h5A);
    
    // Verify read is asynchronous (no clock edge needed)
    // Change dpra and check output updates without clock
    dpra = 8;
    #1;
    if (dpo !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed at address 8");
    end
    
    dpra = 12;
    #1;
    if (dpo !== 8'hFF) begin
      $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed at address 12");
    end
    
    // Verify only written addresses
    check_read(0, 8'hA5);
    check_read(1, 8'h11);
    check_read(2, 8'h22);
    check_read(3, 8'h33);
    check_read(8, 8'h00);
    check_read(12, 8'hFF);
    check_read(DEPTH-1, 8'h5A);
    
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout");
  end

endmodule
