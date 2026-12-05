`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
    // DUT interface
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // Testbench local constants
    localparam CLK_PERIOD = 10;
    localparam logic [addr_width-1:0] FIRST_ADDR = 0;
    localparam logic [addr_width-1:0] LAST_ADDR = depth - 1;
    localparam logic [data_width-1:0] ZERO_DATA = 0;
    localparam logic [data_width-1:0] NONZERO_DATA = 8'hA5;
    
    // Expected memory model
    logic [data_width-1:0] expected_mem [depth];
    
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
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Task to perform a write operation
    task automatic do_write(
        input logic [addr_width-1:0] addr,
        input logic [data_width-1:0] data
    );
        // Drive stimulus away from clock edge
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        // Wait for write to complete
        @(posedge clk);
        #1;
        // Update expected memory
        expected_mem[addr] = data;
        // Deassert write enable
        @(negedge clk);
        we = 0;
    endtask
    
    // Task to check read value
    task automatic check_read(
        input logic [addr_width-1:0] addr,
        input logic [data_width-1:0] expected_data,
        input string check_name
    );
        // Set read address
        @(negedge clk);
        dpra = addr;
        #1; // Allow combinational read to settle
        if (dpo !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Read at addr %0d = %0h, expected %0h", 
                   check_name, addr, dpo, expected_data); end
        end
    endtask
    
    // Initialize memory
    task automatic init_memory();
        for (int i = 0; i < depth; i++) begin
            expected_mem[i] = '0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = '0;
        dpra = '0;
        di = '0;
        init_memory();
        
        // Wait for reset/initialization
        @(negedge clk);
        
        // Test 1: write_first_address
        $display("Testing write_first_address...");
        do_write(FIRST_ADDR, NONZERO_DATA);
        check_read(FIRST_ADDR, NONZERO_DATA, "write_first_address");
        
        // Test 2: write_last_address
        $display("Testing write_last_address...");
        do_write(LAST_ADDR, NONZERO_DATA);
        check_read(LAST_ADDR, NONZERO_DATA, "write_last_address");
        
        // Test 3: write_zero_data
        $display("Testing write_zero_data...");
        do_write(FIRST_ADDR, ZERO_DATA);
        check_read(FIRST_ADDR, ZERO_DATA, "write_zero_data");
        
        // Test 4: write_nonzero_data
        $display("Testing write_nonzero_data...");
        do_write(LAST_ADDR, NONZERO_DATA);
        check_read(LAST_ADDR, NONZERO_DATA, "write_nonzero_data");
        
        // Additional verification: write to multiple addresses
        $display("Testing multiple writes...");
        for (int i = 0; i < depth; i++) begin
            do_write(i[addr_width-1:0], i[data_width-1:0]);
        end
        
        // Verify all writes
        for (int i = 0; i < depth; i++) begin
            check_read(i[addr_width-1:0], i[data_width-1:0], "multiple_writes");
        end
        
        // Test write with we=0 (should not write)
        $display("Testing write disabled...");
        @(negedge clk);
        we = 0;
        a = FIRST_ADDR;
        di = ~expected_mem[FIRST_ADDR];
        @(posedge clk);
        #1;
        check_read(FIRST_ADDR, expected_mem[FIRST_ADDR], "write_disabled");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read mismatch at address %0d: expected %0d, got %0d", 
                addr, expected, dpo); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read not independent of write operation"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed for address 7"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #10000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout"); end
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
    task automatic write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        @(negedge clk);
        we = 0;
    endtask
    
    // Task to check read data
    task automatic check_read(input [addr_width-1:0] addr, input [data_width-1:0] expected, input string scenario);
        @(negedge clk);
        dpra = addr;
        #1; // Small delay for combinational read
        if (dpo !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Read mismatch at addr %0d: expected %0d, got %0d", 
                   scenario, addr, expected, dpo); end
        end
    endtask
    
    // Task to attempt write with we=0 and verify no change
    task automatic verify_no_write(input [addr_width-1:0] addr, input [data_width-1:0] data, input string scenario);
        logic [data_width-1:0] expected_data;
        
        // Read current value before attempted write
        @(negedge clk);
        dpra = addr;
        #1;
        expected_data = dpo;
        
        // Attempt write with we=0
        @(negedge clk);
        we = 0;
        a = addr;
        di = data;
        @(posedge clk);
        @(negedge clk);
        
        // Verify memory unchanged
        dpra = addr;
        #1;
        if (dpo !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Memory changed when we=0 at addr %0d: expected %0d, got %0d", 
                   scenario, addr, expected_data, dpo); end
        end
    endtask
    
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for reset/initialization
        @(negedge clk);
        
        // Test 1: disabled_zero_data - Write zero data with we=0 to uninitialized memory
        // First initialize memory location 0 with known data
        write_data(4'h0, 8'hA5);
        check_read(4'h0, 8'hA5, "disabled_zero_data setup");
        
        // Now attempt to write zero with we=0
        verify_no_write(4'h0, 8'h00, "disabled_zero_data");
        
        // Test 2: disabled_nonzero_data - Write nonzero data with we=0
        // Initialize another location
        write_data(4'h1, 8'h3C);
        check_read(4'h1, 8'h3C, "disabled_nonzero_data setup");
        
        // Attempt to write different nonzero data with we=0
        verify_no_write(4'h1, 8'hF0, "disabled_nonzero_data");
        
        // Additional corner cases
        // Test 3: Multiple addresses with we=0
        write_data(4'h2, 8'h55);
        write_data(4'h3, 8'hAA);
        
        // Attempt writes to multiple addresses with we=0
        verify_no_write(4'h2, 8'h00, "disabled_zero_data multi");
        verify_no_write(4'h3, 8'hFF, "disabled_nonzero_data multi");
        
        // Test 4: Boundary addresses
        write_data(4'hF, 8'h11);
        verify_no_write(4'hF, 8'h22, "disabled_nonzero_data boundary");
        
        // Test 5: Verify all previous data still intact
        check_read(4'h0, 8'hA5, "data integrity check 0");
        check_read(4'h1, 8'h3C, "data integrity check 1");
        check_read(4'h2, 8'h55, "data integrity check 2");
        check_read(4'h3, 8'hAA, "data integrity check 3");
        check_read(4'hF, 8'h11, "data integrity check F");
        
        // Test 6: Write with we=0 to same address multiple times
        verify_no_write(4'h0, 8'hFF, "disabled_nonzero_data repeated");
        verify_no_write(4'h0, 8'h00, "disabled_zero_data repeated");
        check_read(4'h0, 8'hA5, "data integrity after repeated no-writes");
        
        // Test 7: Verify write still works after we=0 tests
        write_data(4'h4, 8'h77);
        check_read(4'h4, 8'h77, "write after disabled tests");
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_ADDRESS_CHANGE =====
module tb_REQ_READ_ADDRESS_CHANGE;
    reg __req_done = 1'b0;
    // DUT interface
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // Testbench variables
    logic [data_width-1:0] expected_data;
    logic [data_width-1:0] mem_ref [depth];
    int test_count;
    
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
    
    // Task to initialize memory with known values
    task initialize_memory();
        begin
            // Initialize all memory locations with known values
            for (int i = 0; i < depth; i++) begin
                mem_ref[i] = i[data_width-1:0];
            end
            
            // Write initial values to DUT
            we = 1;
            for (int i = 0; i < depth; i++) begin
                @(negedge clk);
                a = i[addr_width-1:0];
                di = mem_ref[i];
            end
            @(negedge clk);
            we = 0;
        end
    endtask
    
    // Task to check read address change behavior
    task check_read_address_change(
        input [addr_width-1:0] addr1,
        input [addr_width-1:0] addr2,
        input string scenario
    );
        begin
            // Set read address to addr1 and verify
            @(negedge clk);
            dpra = addr1;
            #1; // Small delay to allow combinational logic to settle
            if (dpo !== mem_ref[addr1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo mismatch at addr1=%0d, expected=%0d, got=%0d", 
                       scenario, addr1, mem_ref[addr1], dpo); end
            end
            
            // Change read address to addr2 and verify without clock edge
            dpra = addr2;
            #1; // Small delay to allow combinational logic to settle
            if (dpo !== mem_ref[addr2]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo mismatch at addr2=%0d, expected=%0d, got=%0d", 
                       scenario, addr2, mem_ref[addr2], dpo); end
            end
            
            $display("INFO: [REQ_READ_ADDRESS_CHANGE] %s: addr change %0d -> %0d verified", 
                     scenario, addr1, addr2);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        test_count = 0;
        
        // Wait for reset/initialization
        #10;
        
        // Initialize memory with known values
        initialize_memory();
        
        // Test scenario: read_first_clock_low
        // Test with clock low, changing read address
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing read_first_clock_low");
        wait (clk == 0);
        check_read_address_change(0, 1, "read_first_clock_low");
        check_read_address_change(2, 3, "read_first_clock_low");
        check_read_address_change(15, 0, "read_first_clock_low");
        
        // Test scenario: read_last_clock_low
        // Test with clock low at the end of address change
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing read_last_clock_low");
        wait (clk == 0);
        check_read_address_change(4, 5, "read_last_clock_low");
        check_read_address_change(6, 7, "read_last_clock_low");
        check_read_address_change(14, 15, "read_last_clock_low");
        
        // Test scenario: read_first_clock_high
        // Test with clock high, changing read address
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing read_first_clock_high");
        wait (clk == 1);
        check_read_address_change(8, 9, "read_first_clock_high");
        check_read_address_change(10, 11, "read_first_clock_high");
        check_read_address_change(13, 14, "read_first_clock_high");
        
        // Test scenario: read_last_clock_high
        // Test with clock high at the end of address change
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing read_last_clock_high");
        wait (clk == 1);
        check_read_address_change(1, 2, "read_last_clock_high");
        check_read_address_change(3, 4, "read_last_clock_high");
        check_read_address_change(12, 13, "read_last_clock_high");
        
        // Additional corner case: rapid address changes
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing rapid address changes");
        @(negedge clk);
        dpra = 0;
        #1;
        if (dpo !== mem_ref[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid change: initial addr mismatch"); end
        end
        
        // Rapid sequential changes
        for (int i = 1; i < depth; i++) begin
            dpra = i[addr_width-1:0];
            #1;
            if (dpo !== mem_ref[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid change: addr=%0d, expected=%0d, got=%0d", 
                       i, mem_ref[i], dpo); end
            end
        end
        
        // Test with write operation happening simultaneously
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing read during write");
        @(negedge clk);
        we = 1;
        a = 5;
        di = 8'hA5;
        dpra = 5;
        #1;
        // Read should still show old value (write hasn't happened yet)
        if (dpo !== mem_ref[5]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read during write: expected old value %0d, got %0d", 
                   mem_ref[5], dpo); end
        end
        
        // Complete the write
        @(posedge clk);
        #1;
        mem_ref[5] = 8'hA5;
        
        // Verify read after write
        if (dpo !== mem_ref[5]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read after write: expected %0d, got %0d", 
                   mem_ref[5], dpo); end
        end
        
        we = 0;
        
        // Test boundary addresses
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing boundary addresses");
        check_read_address_change(0, 15, "boundary_test");
        check_read_address_change(15, 0, "boundary_test");
        
        // Test all addresses in sequence
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing all addresses sequentially");
        for (int i = 0; i < depth; i++) begin
            @(negedge clk);
            dpra = i[addr_width-1:0];
            #1;
            if (dpo !== mem_ref[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] sequential: addr=%0d, expected=%0d, got=%0d", 
                       i, mem_ref[i], dpo); end
            end
        end
        
        // Test with different data patterns
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Testing with different data patterns");
        // Write specific patterns
        @(negedge clk);
        we = 1;
        a = 0;
        di = 8'h00;
        @(negedge clk);
        a = 1;
        di = 8'hFF;
        @(negedge clk);
        a = 2;
        di = 8'h55;
        @(negedge clk);
        a = 3;
        di = 8'hAA;
        @(negedge clk);
        we = 0;
        
        // Update reference memory
        mem_ref[0] = 8'h00;
        mem_ref[1] = 8'hFF;
        mem_ref[2] = 8'h55;
        mem_ref[3] = 8'hAA;
        
        // Verify patterns
        check_read_address_change(0, 1, "pattern_test");
        check_read_address_change(2, 3, "pattern_test");
        check_read_address_change(1, 2, "pattern_test");
        
        // Final check: verify no clock edge is needed for read
        $display("INFO: [REQ_READ_ADDRESS_CHANGE] Verifying no clock edge needed");
        @(negedge clk);
        dpra = 0;
        #1;
        if (dpo !== mem_ref[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock edge: addr=0, expected=%0d, got=%0d", 
                   mem_ref[0], dpo); end
        end
        
        // Change address and verify without any clock edge
        dpra = 1;
        #1;
        if (dpo !== mem_ref[1]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock edge: addr=1, expected=%0d, got=%0d", 
                   mem_ref[1], dpo); end
        end
        
        dpra = 2;
        #1;
        if (dpo !== mem_ref[2]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock edge: addr=2, expected=%0d, got=%0d", 
                   mem_ref[2], dpo); end
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Test timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module raminfr_combined_tb;
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_WRITE_DISABLED u_REQ_WRITE_DISABLED();
    tb_REQ_READ_ADDRESS_CHANGE u_REQ_READ_ADDRESS_CHANGE();

    initial begin
        wait (u_REQ_WRITE_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_WRITE_DISABLED.__req_done && u_REQ_READ_ADDRESS_CHANGE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
