`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read mismatch at address %0d: expected %0d, got %0d", 
               addr, expected, dpo); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Continuous read failed at address 0: expected %0d, got %0d", 
             8'hA5, dpo); end
    end
    
    // Change dpra and verify immediate update
    dpra = DEPTH-1;
    #1;
    if (dpo !== 8'h5A) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Continuous read failed at address %0d: expected %0d, got %0d", 
             DEPTH-1, 8'h5A, dpo); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read during write failed: expected %0d, got %0d", 
             8'hFF, dpo); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_WRITE_DISABLED =====
module tb_REQ_WRITE_DISABLED;
    reg __req_done = 1'b0;
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // DUT instantiation
    raminfr #(
        .addr_width(addr_width),
        .data_width(data_width),
        .depth(depth)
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
    task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
        a = 0;
        di = 0;
    endtask
    
    // Task to read data
    task read_data(input [addr_width-1:0] addr, output [data_width-1:0] data);
        @(negedge clk);
        dpra = addr;
        #2;  // Allow combinational path to settle
        data = dpo;
    endtask
    
    // Task to attempt disabled write
    task attempt_disabled_write(input [addr_width-1:0] addr, input [data_width-1:0] data);
        @(negedge clk);
        we = 0;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
        a = 0;
        di = 0;
    endtask
    
    // Task to verify memory content
    task verify_memory(input [addr_width-1:0] addr, input [data_width-1:0] expected, input string test_name);
        logic [data_width-1:0] read_val;
        read_data(addr, read_val);
        if (read_val !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Address %0d: expected %h, got %h", 
                   test_name, addr, expected, read_val); end
        end
    endtask
    
    // Test disabled write with zero data
    task test_disabled_zero_data();
        // Initialize addresses 0 and 1
        write_data(4'h0, 8'hA5);
        verify_memory(4'h0, 8'hA5, "Initial write addr 0");
        
        write_data(4'h1, 8'h3C);
        verify_memory(4'h1, 8'h3C, "Initial write addr 1");
        
        // Attempt disabled writes with zero data
        attempt_disabled_write(4'h0, 8'h00);
        verify_memory(4'h0, 8'hA5, "Disabled write zero data addr 0");
        
        attempt_disabled_write(4'h1, 8'h00);
        verify_memory(4'h1, 8'h3C, "Disabled write zero data addr 1");
    endtask
    
    // Test disabled write with non-zero data
    task test_disabled_nonzero_data();
        // Initialize addresses 2 and 3
        write_data(4'h2, 8'h5A);
        verify_memory(4'h2, 8'h5A, "Initial write addr 2");
        
        write_data(4'h3, 8'h1E);
        verify_memory(4'h3, 8'h1E, "Initial write addr 3");
        
        // Attempt disabled writes with non-zero data
        attempt_disabled_write(4'h2, 8'hFF);
        verify_memory(4'h2, 8'h5A, "Disabled write non-zero data addr 2");
        
        attempt_disabled_write(4'h3, 8'hE1);
        verify_memory(4'h3, 8'h1E, "Disabled write non-zero data addr 3");
    endtask
    
    // Test all addresses
    task test_all_addresses();
        logic [data_width-1:0] expected;
        
        for (int i = 0; i < depth; i++) begin
            // Initialize each address with unique value
            expected = i[data_width-1:0];
            write_data(i[addr_width-1:0], expected);
            verify_memory(i[addr_width-1:0], expected, "Initial write all addresses");
            
            // Attempt disabled write with different data
            attempt_disabled_write(i[addr_width-1:0], ~expected);
            verify_memory(i[addr_width-1:0], expected, "Disabled write all addresses");
        end
    endtask
    
    // Test edge cases
    task test_edge_cases();
        // Test address 5 with same address for read and write
        write_data(4'h5, 8'h77);
        verify_memory(4'h5, 8'h77, "Initial write addr 5");
        
        // Set read address to same as write address
        @(negedge clk);
        dpra = 4'h5;
        #2;
        
        // Attempt disabled write to same address
        attempt_disabled_write(4'h5, 8'h88);
        verify_memory(4'h5, 8'h77, "Disabled write same addr as read");
        
        // Test multiple clock cycles with we=0
        write_data(4'h6, 8'h99);
        verify_memory(4'h6, 8'h99, "Initial write addr 6");
        
        @(negedge clk);
        we = 0;
        a = 4'h6;
        di = 8'h66;
        repeat (3) @(posedge clk);
        #1;
        we = 0;
        a = 0;
        di = 0;
        verify_memory(4'h6, 8'h99, "Disabled write multiple cycles");
        
        // Test boundary addresses
        write_data(4'hF, 8'h0F);
        verify_memory(4'hF, 8'h0F, "Initial write addr F");
        
        attempt_disabled_write(4'hF, 8'hF0);
        verify_memory(4'hF, 8'h0F, "Disabled write boundary F");
        
        write_data(4'h0, 8'h01);
        verify_memory(4'h0, 8'h01, "Initial write addr 0 boundary");
        
        attempt_disabled_write(4'h0, 8'h10);
        verify_memory(4'h0, 8'h01, "Disabled write boundary 0");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for initialization
        #20;
        
        // Run all tests
        test_disabled_zero_data();
        test_disabled_nonzero_data();
        test_all_addresses();
        test_edge_cases();
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_ADDRESS_CHANGE =====
module tb_REQ_READ_ADDRESS_CHANGE;
    reg __req_done = 1'b0;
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
    
    // Task to write data
    task automatic write_data(input [3:0] addr, input [7:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
    endtask
    
    // Task to check read output
    task automatic check_read(input [3:0] addr, input [7:0] expected, input string scenario);
        dpra = addr;
        #1; // Allow combinational path to settle
        if (dpo !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpra=%0d expected=%0d got=%0d", 
                   scenario, addr, expected, dpo); end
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
        
        // Write test data to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            write_data(i[3:0], i[7:0]);
        end
        
        // Test 1: read_first_clock_low - Read address changes while clock is low
        @(negedge clk);
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: initial read failed"); end
        end
        
        // Change read address while clock is low
        dpra = 4'h5;
        #1;
        if (dpo !== 8'h05) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: address change to 5 failed"); end
        end
        
        // Change to another address while still low
        dpra = 4'hA;
        #1;
        if (dpo !== 8'h0A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: address change to A failed"); end
        end
        
        // Test 2: read_last_clock_low - Read address changes at end of clock low period
        @(negedge clk);
        dpra = 4'h1;
        #1;
        if (dpo !== 8'h01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: initial read failed"); end
        end
        
        // Change address just before clock rises
        dpra = 4'hF;
        #3; // Wait until just before posedge
        if (dpo !== 8'h0F) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: address change to F failed"); end
        end
        
        // Test 3: read_first_clock_high - Read address changes while clock is high
        @(posedge clk);
        #1;
        dpra = 4'h2;
        #1;
        if (dpo !== 8'h02) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: address change to 2 failed"); end
        end
        
        // Change to another address while still high
        dpra = 4'h7;
        #1;
        if (dpo !== 8'h07) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: address change to 7 failed"); end
        end
        
        // Test 4: read_last_clock_high - Read address changes at end of clock high period
        @(posedge clk);
        #1;
        dpra = 4'h3;
        #1;
        if (dpo !== 8'h03) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: initial read failed"); end
        end
        
        // Change address just before clock falls
        dpra = 4'hC;
        #3; // Wait until just before negedge
        if (dpo !== 8'h0C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: address change to C failed"); end
        end
        
        // Additional corner case: rapid address changes
        @(negedge clk);
        dpra = 4'h4;
        #1;
        if (dpo !== 8'h04) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid changes: first address failed"); end
        end
        
        dpra = 4'h8;
        #1;
        if (dpo !== 8'h08) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid changes: second address failed"); end
        end
        
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid changes: third address failed"); end
        end
        
        // Test with write operation happening simultaneously
        @(negedge clk);
        we = 1;
        a = 4'hB;
        di = 8'hAB;
        dpra = 4'hB;
        @(posedge clk);
        #1;
        we = 0;
        // After write, read should show new data (asynchronous read)
        if (dpo !== 8'hAB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] write-read same address: expected %0h got %0h", 8'hAB, dpo); end
        end
        
        // Verify read of different address during write
        dpra = 4'h6;
        #1;
        if (dpo !== 8'h06) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read during write: expected %0h got %0h", 8'h06, dpo); end
        end
        
        // Final check: verify all addresses still readable
        for (int i = 0; i < DEPTH; i++) begin
            if (i != 4'hB) begin
                check_read(i[3:0], i[7:0], "final verification");
            end
        end
        
        // Check the modified address
        check_read(4'hB, 8'hAB, "final verification modified");
        
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module raminfr_combined_tb;
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_WRITE_DISABLED u_REQ_WRITE_DISABLED();
    tb_REQ_READ_ADDRESS_CHANGE u_REQ_READ_ADDRESS_CHANGE();

    initial begin
        wait (u_REQ_READ_OPERATION.__req_done && u_REQ_WRITE_DISABLED.__req_done && u_REQ_READ_ADDRESS_CHANGE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
