`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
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
    
    // Expected memory model
    logic [DATA_WIDTH-1:0] expected_mem [DEPTH];
    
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
    
    // Task to perform write and verify
    task automatic write_and_check(
        input [ADDR_WIDTH-1:0] write_addr,
        input [DATA_WIDTH-1:0] write_data,
        input string test_name
    );
        // Drive stimulus away from clock edge
        @(negedge clk);
        we = 1;
        a = write_addr;
        di = write_data;
        dpra = write_addr;  // Read same address to verify
        
        // Wait for write to complete
        @(posedge clk);
        @(negedge clk);
        
        // Check write result
        if (dpo !== write_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Expected data %0h at address %0d, got %0h", 
                   test_name, write_data, write_addr, dpo); end
        end
        
        // Update expected memory
        expected_mem[write_addr] = write_data;
        
        // Deassert write enable
        we = 0;
    endtask
    
    // Task to verify read value
    task automatic check_read(
        input [ADDR_WIDTH-1:0] read_addr,
        input [DATA_WIDTH-1:0] expected_data,
        input string test_name
    );
        @(negedge clk);
        we = 0;
        dpra = read_addr;
        @(negedge clk);
        if (dpo !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Address %0d expected %0h, got %0h", 
                   test_name, read_addr, expected_data, dpo); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize expected memory to unknown
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 'x;
        end
        
        // Wait for initialization
        @(negedge clk);
        
        // Test 1: Write to first address
        write_and_check(0, 8'hA5, "write_first_address");
        
        // Test 2: Write to last address
        write_and_check(DEPTH-1, 8'h5A, "write_last_address");
        
        // Test 3: Write zero data
        write_and_check(5, 8'h00, "write_zero_data");
        
        // Test 4: Write non-zero data
        write_and_check(10, 8'hFF, "write_nonzero_data");
        
        // Additional verification: Write to multiple addresses and verify independence
        // Write to address 1
        write_and_check(1, 8'h11, "write_addr_1");
        
        // Write to address 2
        write_and_check(2, 8'h22, "write_addr_2");
        
        // Verify address 1 still has correct data
        check_read(1, 8'h11, "data_corruption_check");
        
        // Verify address 2 still has correct data
        check_read(2, 8'h22, "data_corruption_check");
        
        // Verify first address still has correct data
        check_read(0, 8'hA5, "data_corruption_check");
        
        // Verify last address still has correct data
        check_read(DEPTH-1, 8'h5A, "data_corruption_check");
        
        // Test write with we=0 (should not write)
        // First initialize address 3 with known data
        write_and_check(3, 8'h55, "init_addr_3");
        
        // Now attempt write with we=0
        @(negedge clk);
        we = 0;
        a = 3;
        di = 8'h99;
        dpra = 3;
        @(posedge clk);
        @(negedge clk);
        if (dpo !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write occurred when we=0: Address 3 expected 0x55, got %0h", dpo); end
        end
        
        // Test write to all addresses with different data
        for (int i = 0; i < DEPTH; i++) begin
            write_and_check(i, i[7:0], $sformatf("write_all_addr_%0d", i));
        end
        
        // Final verification of all addresses
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, i[7:0], $sformatf("final_verify_addr_%0d", i));
        end
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ADDR_WIDTH = 4;
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;
    
    // Testbench signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    logic [DATA_WIDTH-1:0] dpo;
    
    // Expected memory model
    logic [DATA_WIDTH-1:0] mem [DEPTH];
    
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
    
    // Task to write data
    task write_data(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1'b1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            we = 1'b0;
            mem[addr] = data;
        end
    endtask
    
    // Task to check read operation
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
        begin
            @(negedge clk);
            dpra = addr;
            #1; // Small delay to avoid race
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
        
        // Initialize memory model
        for (int i = 0; i < DEPTH; i++) begin
            mem[i] = 0;
        end
        
        // Wait for reset/initialization
        @(negedge clk);
        
        // Test 1: read_first_address (address 0)
        // Write known data to address 0
        write_data(0, 8'hA5);
        // Read from address 0
        check_read(0, 8'hA5);
        
        // Test 2: read_last_address (address DEPTH-1)
        // Write known data to last address
        write_data(DEPTH-1, 8'h5A);
        // Read from last address
        check_read(DEPTH-1, 8'h5A);
        
        // Test 3: read_zero_data
        // Write zero data to address 5
        write_data(5, 8'h00);
        // Read zero data
        check_read(5, 8'h00);
        
        // Test 4: read_nonzero_data
        // Write non-zero data to address 10
        write_data(10, 8'hFF);
        // Read non-zero data
        check_read(10, 8'hFF);
        
        // Additional test: verify continuous availability (asynchronous read)
        // Write data, then change read address without clock edge
        write_data(3, 8'h3C);
        @(negedge clk);
        dpra = 3;
        #1;
        if (dpo !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed at address 3: expected %0d, got %0d", 
                   8'h3C, dpo); end
        end
        
        // Test reading multiple addresses in sequence
        write_data(1, 8'h11);
        write_data(2, 8'h22);
        write_data(3, 8'h33);
        
        check_read(1, 8'h11);
        check_read(2, 8'h22);
        check_read(3, 8'h33);
        
        // Test that read is independent of write enable
        @(negedge clk);
        we = 1'b1;
        a = 7;
        di = 8'h77;
        dpra = 1; // Read from address 1 while writing to address 7
        #1;
        if (dpo !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read during write failed: expected %0d, got %0d", 
                   8'h11, dpo); end
        end
        @(posedge clk);
        #1;
        we = 1'b0;
        mem[7] = 8'h77;
        
        // Verify the write actually happened
        check_read(7, 8'h77);
        
        // Test boundary conditions
        // Write to all addresses and verify
        for (int i = 0; i < DEPTH; i++) begin
            write_data(i, i[7:0]);
        end
        
        // Read all addresses and verify
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, i[7:0]);
        end
        
        // Test simultaneous read/write at different addresses
        @(negedge clk);
        we = 1'b1;
        a = 12;
        di = 8'hCC;
        dpra = 5; // Read from address 5 (contains 0x05)
        #1;
        if (dpo !== 8'h05) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Simultaneous read/write failed: expected %0d, got %0d", 
                   8'h05, dpo); end
        end
        @(posedge clk);
        #1;
        we = 1'b0;
        mem[12] = 8'hCC;
        
        // Verify the write
        check_read(12, 8'hCC);
        
        // All tests passed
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
    // DUT interface signals
    logic clk;
    logic we;
    logic [3:0] a;
    logic [3:0] dpra;
    logic [7:0] di;
    logic [7:0] dpo;
    
    // Testbench control
    integer test_count;
    
    // DUT instantiation
    raminfr dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );
    
    // Clock generation task
    task toggle_clk;
        begin
            clk = 0;
            #5;
            clk = 1;
            #5;
            clk = 0;
        end
    endtask
    
    // Write data to memory (helper task)
    task write_mem;
        input [3:0] addr;
        input [7:0] data;
        begin
            we = 1;
            a = addr;
            di = data;
            toggle_clk;
            we = 0;
        end
    endtask
    
    // Read and check memory content
    task check_mem;
        input [3:0] addr;
        input [7:0] expected;
        input string check_name;
        begin
            dpra = addr;
            #1; // Allow combinational read to settle
            if (dpo !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Address %0d: Expected %0d, Got %0d", 
                       check_name, addr, expected, dpo); end
            end
        end
    endtask
    
    // Test scenario: disabled_zero_data
    // Verify no write occurs when we=0 and di=0
    task test_disabled_zero_data;
        begin
            $display("  Testing disabled_zero_data...");
            
            // Initialize memory location 0 with known value
            write_mem(0, 8'hA5);
            check_mem(0, 8'hA5, "Initial write");
            
            // Attempt write with we=0, di=0
            we = 0;
            a = 0;
            di = 8'h00;
            toggle_clk;
            
            // Verify memory unchanged
            check_mem(0, 8'hA5, "Disabled write with zero data");
            
            // Also verify other addresses unaffected
            write_mem(1, 8'h3C);
            we = 0;
            a = 1;
            di = 8'h00;
            toggle_clk;
            check_mem(1, 8'h3C, "Disabled write zero data addr1");
        end
    endtask
    
    // Test scenario: disabled_nonzero_data
    // Verify no write occurs when we=0 and di is non-zero
    task test_disabled_nonzero_data;
        begin
            $display("  Testing disabled_nonzero_data...");
            
            // Initialize memory location 2 with known value
            write_mem(2, 8'h1E);
            check_mem(2, 8'h1E, "Initial write addr2");
            
            // Attempt write with we=0, di non-zero
            we = 0;
            a = 2;
            di = 8'hFF;
            toggle_clk;
            
            // Verify memory unchanged
            check_mem(2, 8'h1E, "Disabled write with non-zero data");
            
            // Test with different non-zero data
            write_mem(3, 8'h55);
            we = 0;
            a = 3;
            di = 8'hAA;
            toggle_clk;
            check_mem(3, 8'h55, "Disabled write non-zero data addr3");
            
            // Test multiple addresses with we=0
            write_mem(4, 8'h12);
            write_mem(5, 8'h34);
            we = 0;
            a = 4;
            di = 8'h56;
            toggle_clk;
            a = 5;
            di = 8'h78;
            toggle_clk;
            check_mem(4, 8'h12, "Disabled write addr4");
            check_mem(5, 8'h34, "Disabled write addr5");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        test_count = 0;
        
        // Wait for initialization
        #10;
        
        $display("Starting REQ_WRITE_DISABLED tests...");
        
        // Run test scenarios
        test_disabled_zero_data();
        test_disabled_nonzero_data();
        
        // Additional edge case: verify we=0 doesn't affect read operation
        $display("  Testing read during disabled write...");
        write_mem(6, 8'h99);
        we = 0;
        a = 6;
        di = 8'h11;
        dpra = 6;
        #1;
        if (dpo !== 8'h99) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read during disabled write - Expected %0d, Got %0d", 8'h99, dpo); end
        end
        toggle_clk;
        check_mem(6, 8'h99, "Memory after disabled write with read");
        
        // Verify all previously written data remains intact
        check_mem(0, 8'hA5, "Final check addr0");
        check_mem(1, 8'h3C, "Final check addr1");
        check_mem(2, 8'h1E, "Final check addr2");
        check_mem(3, 8'h55, "Final check addr3");
        check_mem(4, 8'h12, "Final check addr4");
        check_mem(5, 8'h34, "Final check addr5");
        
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
    
    // Test task to write data
    task write_data(input [3:0] addr, input [7:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        @(negedge clk);
        we = 0;
    endtask
    
    // Test task to check read address change
    task check_read_address_change(input [3:0] addr, input [7:0] expected_data, input string scenario);
        // Set read address
        dpra = addr;
        // Small delay for combinational logic to settle
        #1;
        if (dpo !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo = %0h, expected = %0h at address %0h", 
                   scenario, dpo, expected_data, addr); end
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
        
        // Test scenario: read_first_clock_low
        // Read address changes while clock is low
        @(negedge clk);
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: dpo = %0h, expected = %0h", dpo, 8'h00); end
        end
        
        // Change read address while clock is still low
        dpra = 4'h1;
        #1;
        if (dpo !== 8'h01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: dpo = %0h, expected = %0h", dpo, 8'h01); end
        end
        
        // Test scenario: read_last_clock_low
        // Change read address just before clock goes low
        @(posedge clk);
        #1;
        dpra = 4'h2;
        #1;
        if (dpo !== 8'h02) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: dpo = %0h, expected = %0h", dpo, 8'h02); end
        end
        
        // Change read address while clock is high
        dpra = 4'h3;
        #1;
        if (dpo !== 8'h03) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: dpo = %0h, expected = %0h", dpo, 8'h03); end
        end
        
        // Test scenario: read_first_clock_high
        // Read address changes just after clock goes high
        @(posedge clk);
        #1;
        dpra = 4'h4;
        #1;
        if (dpo !== 8'h04) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, 8'h04); end
        end
        
        // Change read address while clock is high
        dpra = 4'h5;
        #1;
        if (dpo !== 8'h05) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, 8'h05); end
        end
        
        // Test scenario: read_last_clock_high
        // Change read address just before clock goes high
        @(negedge clk);
        #1;
        dpra = 4'h6;
        #1;
        if (dpo !== 8'h06) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: dpo = %0h, expected = %0h", dpo, 8'h06); end
        end
        
        // Change read address while clock is low
        dpra = 4'h7;
        #1;
        if (dpo !== 8'h07) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: dpo = %0h, expected = %0h", dpo, 8'h07); end
        end
        
        // Additional comprehensive checks
        // Test all addresses with various clock states
        for (int i = 8; i < DEPTH; i++) begin
            // Test while clock is low
            @(negedge clk);
            dpra = i[3:0];
            #1;
            if (dpo !== i[7:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] address %0d while clock low: dpo = %0h, expected = %0h", 
                       i, dpo, i[7:0]); end
            end
            
            // Test while clock is high
            @(posedge clk);
            dpra = i[3:0];
            #1;
            if (dpo !== i[7:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] address %0d while clock high: dpo = %0h, expected = %0h", 
                       i, dpo, i[7:0]); end
            end
        end
        
        // Test rapid address changes
        @(negedge clk);
        for (int i = 0; i < DEPTH; i++) begin
            dpra = i[3:0];
            #1;
            if (dpo !== i[7:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid change address %0d: dpo = %0h, expected = %0h", 
                       i, dpo, i[7:0]); end
            end
        end
        
        // Test address change during write operation
        write_data(4'hF, 8'hAB);
        @(negedge clk);
        dpra = 4'hF;
        #1;
        if (dpo !== 8'hAB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read after write: dpo = %0h, expected = %0h", dpo, 8'hAB); end
        end
        
        // Test simultaneous read/write with different addresses
        @(negedge clk);
        we = 1;
        a = 4'hE;
        di = 8'hCD;
        dpra = 4'hF;
        #1;
        if (dpo !== 8'hAB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] simultaneous read/write: dpo = %0h, expected = %0h", dpo, 8'hAB); end
        end
        @(posedge clk);
        @(negedge clk);
        we = 0;
        
        // Verify the write completed
        dpra = 4'hE;
        #1;
        if (dpo !== 8'hCD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] verify write: dpo = %0h, expected = %0h", dpo, 8'hCD); end
        end
        
        // Test address change with no clock activity
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock activity: dpo = %0h, expected = %0h", dpo, 8'h00); end
        end
        
        dpra = 4'h1;
        #1;
        if (dpo !== 8'h01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock activity: dpo = %0h, expected = %0h", dpo, 8'h01); end
        end
        
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
