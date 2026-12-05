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
    
    // Testbench variables
    logic [data_width-1:0] expected_mem [0:depth-1];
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
    
    // Initialize memory
    task initialize_memory();
        for (int i = 0; i < depth; i++) begin
            expected_mem[i] = '0;
        end
    endtask
    
    // Write operation task
    task write_operation(
        input [addr_width-1:0] write_addr,
        input [data_width-1:0] write_data
    );
        // Drive stimulus away from clock edge
        @(negedge clk);
        we = 1;
        a = write_addr;
        di = write_data;
        dpra = write_addr; // Read same address to verify
        @(posedge clk);
        #1; // Small delay after clock edge
        // Check write operation
        if (dpo !== write_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write to address %0d with data %0h failed. Expected %0h, got %0h", 
                   write_addr, write_data, write_data, dpo); end
        end
        // Update expected memory
        expected_mem[write_addr] = write_data;
        // Deassert write enable
        @(negedge clk);
        we = 0;
    endtask
    
    // Verify read operation after write
    task verify_read(
        input [addr_width-1:0] read_addr,
        input [data_width-1:0] expected_data
    );
        @(negedge clk);
        dpra = read_addr;
        #1;
        if (dpo !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read from address %0d failed. Expected %0h, got %0h", 
                   read_addr, expected_data, dpo); end
        end
    endtask
    
    // Test scenario: write_first_address
    task test_write_first_address();
        $display("Testing write to first address (0)");
        write_operation(0, 8'hA5);
        verify_read(0, 8'hA5);
        test_count++;
    endtask
    
    // Test scenario: write_last_address
    task test_write_last_address();
        $display("Testing write to last address (%0d)", depth-1);
        write_operation(depth-1, 8'h5A);
        verify_read(depth-1, 8'h5A);
        test_count++;
    endtask
    
    // Test scenario: write_zero_data
    task test_write_zero_data();
        $display("Testing write of zero data");
        write_operation(5, 8'h00);
        verify_read(5, 8'h00);
        test_count++;
    endtask
    
    // Test scenario: write_nonzero_data
    task test_write_nonzero_data();
        $display("Testing write of nonzero data");
        write_operation(10, 8'hFF);
        verify_read(10, 8'hFF);
        test_count++;
    endtask
    
    // Test write with we=0 (should not write)
    task test_write_disabled();
        logic [data_width-1:0] old_data;
        $display("Testing write with we=0 (should not write)");
        
        // First write known data
        write_operation(3, 8'h33);
        old_data = expected_mem[3];
        
        // Attempt write with we=0
        @(negedge clk);
        we = 0;
        a = 3;
        di = 8'h99;
        dpra = 3;
        @(posedge clk);
        #1;
        // Verify data unchanged
        if (dpo !== old_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write occurred when we=0. Expected %0h, got %0h", 
                   old_data, dpo); end
        end
        test_count++;
    endtask
    
    // Test multiple writes to different addresses
    task test_multiple_writes();
        $display("Testing multiple writes to different addresses");
        for (int i = 0; i < 4; i++) begin
            write_operation(i*4, 8'h10 + i);
            verify_read(i*4, 8'h10 + i);
        end
        test_count++;
    endtask
    
    // Test write to same address multiple times
    task test_overwrite_same_address();
        $display("Testing overwrite of same address");
        write_operation(7, 8'h11);
        write_operation(7, 8'h22);
        write_operation(7, 8'h33);
        verify_read(7, 8'h33);
        test_count++;
    endtask
    
    // Test write all addresses
    task test_write_all_addresses();
        $display("Testing write to all addresses");
        for (int i = 0; i < depth; i++) begin
            write_operation(i, i[data_width-1:0]);
        end
        // Verify all addresses
        for (int i = 0; i < depth; i++) begin
            verify_read(i, i[data_width-1:0]);
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        initialize_memory();
        
        // Wait for initial reset/startup
        @(negedge clk);
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Run all test scenarios
        test_write_first_address();
        test_write_last_address();
        test_write_zero_data();
        test_write_nonzero_data();
        test_write_disabled();
        test_multiple_writes();
        test_overwrite_same_address();
        test_write_all_addresses();
        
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read mismatch at address %0d: expected %0d, got %0d", 
               addr, expected, dpo); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed at address 8"); end
    end
    
    dpra = 12;
    #1;
    if (dpo !== 8'hFF) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed at address 12"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_WRITE_DISABLED =====
module tb_REQ_WRITE_DISABLED;
    reg __req_done = 1'b0;
    // DUT parameters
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
    integer i;
    logic [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];
    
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
    
    // Task to initialize memory with known values
    task initialize_memory();
        begin
            // Write known values to all memory locations
            we = 0;
            for (i = 0; i < DEPTH; i = i + 1) begin
                @(negedge clk);
                we = 1;
                a = i;
                di = i * 2 + 1;  // Known pattern
                expected_mem[i] = i * 2 + 1;
            end
            @(negedge clk);
            we = 0;
            #1;
        end
    endtask
    
    // Task to check memory content at specific address
    task check_memory_content(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
        begin
            dpra = addr;
            #1;  // Small delay for combinational read
            if (dpo !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory content mismatch at address %0d: expected %0d, got %0d", 
                       addr, expected, dpo); end
            end
        end
    endtask
    
    // Task to verify write disabled with zero data
    task test_disabled_zero_data();
        begin
            $display("Testing write disabled with zero data...");
            
            // Test: we=0, di=0, should not change memory
            @(negedge clk);
            we = 0;
            a = 3;
            di = 0;
            dpra = 3;
            #1;
            check_memory_content(3, expected_mem[3]);
            
            // Test another address
            @(negedge clk);
            a = 7;
            di = 0;
            dpra = 7;
            #1;
            check_memory_content(7, expected_mem[7]);
            
            // Test all addresses with zero data
            for (i = 0; i < DEPTH; i = i + 1) begin
                @(negedge clk);
                a = i;
                di = 0;
                dpra = i;
                #1;
                check_memory_content(i, expected_mem[i]);
            end
        end
    endtask
    
    // Task to verify write disabled with non-zero data
    task test_disabled_nonzero_data();
        begin
            $display("Testing write disabled with non-zero data...");
            
            // Test: we=0, di=non-zero, should not change memory
            @(negedge clk);
            we = 0;
            a = 2;
            di = 8'hFF;
            dpra = 2;
            #1;
            check_memory_content(2, expected_mem[2]);
            
            // Test another address
            @(negedge clk);
            a = 5;
            di = 8'hA5;
            dpra = 5;
            #1;
            check_memory_content(5, expected_mem[5]);
            
            // Test all addresses with different non-zero data
            for (i = 0; i < DEPTH; i = i + 1) begin
                @(negedge clk);
                a = i;
                di = 8'hFF - i;  // Different non-zero value for each address
                dpra = i;
                #1;
                check_memory_content(i, expected_mem[i]);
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
        #10;
        
        // Initialize memory once
        initialize_memory();
        
        // Run test scenarios
        test_disabled_zero_data();
        test_disabled_nonzero_data();
        
        // Additional edge case: write disabled at boundary addresses
        $display("Testing write disabled at boundary addresses...");
        
        // Test address 0
        @(negedge clk);
        we = 0;
        a = 0;
        di = 8'h55;
        dpra = 0;
        #1;
        check_memory_content(0, expected_mem[0]);
        
        // Test last address
        @(negedge clk);
        a = DEPTH - 1;
        di = 8'hAA;
        dpra = DEPTH - 1;
        #1;
        check_memory_content(DEPTH - 1, expected_mem[DEPTH - 1]);
        
        // Test with we=0 and same address for read/write
        @(negedge clk);
        a = 4;
        di = 8'h33;
        dpra = 4;
        #1;
        check_memory_content(4, expected_mem[4]);
        
        // Final check: verify all memory contents are unchanged
        $display("Verifying all memory contents unchanged...");
        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge clk);
            dpra = i;
            #1;
            check_memory_content(i, expected_mem[i]);
        end
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Testbench timeout"); end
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
    
    // Shadow memory to track expected values
    logic [DATA_WIDTH-1:0] shadow_mem [0:DEPTH-1];
    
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
    
    // Task to write data and update shadow memory
    task write_data(input [3:0] addr, input [7:0] data);
        begin
            @(negedge clk);
            we = 1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            we = 0;
            shadow_mem[addr] = data;
        end
    endtask
    
    // Task to check read address change
    task check_read_address_change(input [3:0] addr, input string scenario);
        begin
            logic [7:0] expected_data;
            expected_data = shadow_mem[addr];
            @(negedge clk);
            dpra = addr;
            #1; // Small delay for combinational logic to settle
            if (dpo !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo = %0h, expected = %0h at address %0d", scenario, dpo, expected_data, addr); end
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
        
        // Initialize shadow memory
        for (int i = 0; i < DEPTH; i++) begin
            shadow_mem[i] = 8'h00;
        end
        
        // Wait for initialization
        @(negedge clk);
        #1;
        
        // Write test data to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            write_data(i[3:0], i[7:0]);
        end
        
        // Test scenario: read_first_clock_low
        // Read address changes while clock is low
        @(negedge clk);
        dpra = 4'h0;
        #1;
        if (dpo !== shadow_mem[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: dpo = %0h, expected = %0h", dpo, shadow_mem[0]); end
        end
        
        // Change read address while clock is still low
        #2;
        dpra = 4'h1;
        #1;
        if (dpo !== shadow_mem[1]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: dpo = %0h, expected = %0h", dpo, shadow_mem[1]); end
        end
        
        // Test scenario: read_last_clock_low
        // Change read address just before clock goes low
        @(posedge clk);
        #1;
        dpra = 4'h2;
        #1;
        if (dpo !== shadow_mem[2]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: dpo = %0h, expected = %0h", dpo, shadow_mem[2]); end
        end
        
        // Test scenario: read_first_clock_high
        // Read address changes while clock is high
        @(posedge clk);
        #1;
        dpra = 4'h3;
        #1;
        if (dpo !== shadow_mem[3]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, shadow_mem[3]); end
        end
        
        // Change read address while clock is still high
        #2;
        dpra = 4'h4;
        #1;
        if (dpo !== shadow_mem[4]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, shadow_mem[4]); end
        end
        
        // Test scenario: read_last_clock_high
        // Change read address just before clock goes high
        @(negedge clk);
        #1;
        dpra = 4'h5;
        #1;
        if (dpo !== shadow_mem[5]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: dpo = %0h, expected = %0h", dpo, shadow_mem[5]); end
        end
        
        // Additional comprehensive tests
        // Test all addresses with random access pattern
        for (int i = 0; i < 20; i++) begin
            int rand_addr;
            rand_addr = $urandom_range(0, DEPTH-1);
            check_read_address_change(rand_addr[3:0], "random_access");
        end
        
        // Test address change during write operation
        // Write to address 6 while reading from address 7
        @(negedge clk);
        we = 1;
        a = 4'h6;
        di = 8'hFF;
        dpra = 4'h7;
        #1;
        if (dpo !== shadow_mem[7]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] concurrent_write_read: dpo = %0h, expected = %0h", dpo, shadow_mem[7]); end
        end
        @(posedge clk);
        #1;
        we = 0;
        shadow_mem[6] = 8'hFF; // Update shadow memory after write
        
        // Verify write completed correctly
        check_read_address_change(4'h6, "write_verification");
        
        // Test rapid address changes
        @(negedge clk);
        dpra = 4'h8;
        #1;
        if (dpo !== shadow_mem[8]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid_change_1: dpo = %0h, expected = %0h", dpo, shadow_mem[8]); end
        end
        #1;
        dpra = 4'h9;
        #1;
        if (dpo !== shadow_mem[9]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid_change_2: dpo = %0h, expected = %0h", dpo, shadow_mem[9]); end
        end
        #1;
        dpra = 4'hA;
        #1;
        if (dpo !== shadow_mem[10]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid_change_3: dpo = %0h, expected = %0h", dpo, shadow_mem[10]); end
        end
        
        // Test boundary addresses
        check_read_address_change(4'h0, "boundary_low");
        check_read_address_change(4'hF, "boundary_high");
        
        // Test address change with no clock activity
        // Hold clock low and change address
        @(negedge clk);
        #10;
        dpra = 4'hB;
        #1;
        if (dpo !== shadow_mem[11]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no_clock_activity: dpo = %0h, expected = %0h", dpo, shadow_mem[11]); end
        end
        
        // Test address change with clock high and no activity
        @(posedge clk);
        #10;
        dpra = 4'hC;
        #1;
        if (dpo !== shadow_mem[12]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] clock_high_no_activity: dpo = %0h, expected = %0h", dpo, shadow_mem[12]); end
        end
        
        // Final comprehensive check - verify all addresses still readable
        for (int i = 0; i < DEPTH; i++) begin
            check_read_address_change(i[3:0], "final_verification");
        end
        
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
