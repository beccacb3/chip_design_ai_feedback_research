`timescale 1ns/1ps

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
    integer errors = 0;
    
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
    
    // Task to perform write operation
    task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
    endtask
    
    // Task to check read output
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected, input string req_id, input string scenario);
        dpra = addr;
        #1; // Allow combinational read to settle
        if (dpo !== expected) begin
            $fatal(1, "FAIL [%s] %s: Expected %0h at address %0d, got %0h", req_id, scenario, expected, addr, dpo);
        end
    endtask
    
    // Task to initialize memory with known values
    task init_memory();
        // Write known values to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            write_mem(i[ADDR_WIDTH-1:0], (i * 3) % 256);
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
        
        // Initialize memory with known values
        init_memory();
        
        // ============================================
        // [REQ_WRITE_OPERATION] Tests
        // ============================================
        $display("Testing [REQ_WRITE_OPERATION]...");
        
        // write_first_address
        write_mem(0, 8'hA5);
        check_read(0, 8'hA5, "REQ_WRITE_OPERATION", "write_first_address");
        
        // write_last_address
        write_mem(DEPTH-1, 8'h5A);
        check_read(DEPTH-1, 8'h5A, "REQ_WRITE_OPERATION", "write_last_address");
        
        // write_zero_data
        write_mem(1, 8'h00);
        check_read(1, 8'h00, "REQ_WRITE_OPERATION", "write_zero_data");
        
        // write_nonzero_data
        write_mem(2, 8'hFF);
        check_read(2, 8'hFF, "REQ_WRITE_OPERATION", "write_nonzero_data");
        
        // ============================================
        // [REQ_READ_OPERATION] Tests
        // ============================================
        $display("Testing [REQ_READ_OPERATION]...");
        
        // read_first_address (already written)
        check_read(0, 8'hA5, "REQ_READ_OPERATION", "read_first_address");
        
        // read_last_address (already written)
        check_read(DEPTH-1, 8'h5A, "REQ_READ_OPERATION", "read_last_address");
        
        // read_zero_data (already written)
        check_read(1, 8'h00, "REQ_READ_OPERATION", "read_zero_data");
        
        // read_nonzero_data (already written)
        check_read(2, 8'hFF, "REQ_READ_OPERATION", "read_nonzero_data");
        
        // ============================================
        // [REQ_READ_WRITE_INDEPENDENCE] Tests
        // ============================================
        $display("Testing [REQ_READ_WRITE_INDEPENDENCE]...");
        
        // write_first_read_last
        // Set read address to last address
        dpra = DEPTH-1;
        #1;
        // Write to first address
        write_mem(0, 8'h11);
        // Check that read output still shows last address data
        if (dpo !== 8'h5A) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE] write_first_read_last: Expected %0h at address %0d, got %0h", 8'h5A, DEPTH-1, dpo);
        end
        
        // write_last_read_first
        // Set read address to first address
        dpra = 0;
        #1;
        // Write to last address
        write_mem(DEPTH-1, 8'h22);
        // Check that read output still shows first address data
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE] write_last_read_first: Expected %0h at address %0d, got %0h", 8'h11, 0, dpo);
        end
        
        // ============================================
        // [REQ_WRITE_DISABLED] Tests
        // ============================================
        $display("Testing [REQ_WRITE_DISABLED]...");
        
        // disabled_zero_data
        // Write known value first
        write_mem(3, 8'h33);
        // Attempt write with we=0
        @(negedge clk);
        we = 0;
        a = 3;
        di = 8'h00;
        @(posedge clk);
        #1;
        // Check memory unchanged
        check_read(3, 8'h33, "REQ_WRITE_DISABLED", "disabled_zero_data");
        
        // disabled_nonzero_data
        // Write known value first
        write_mem(4, 8'h44);
        // Attempt write with we=0
        @(negedge clk);
        we = 0;
        a = 4;
        di = 8'hFF;
        @(posedge clk);
        #1;
        // Check memory unchanged
        check_read(4, 8'h44, "REQ_WRITE_DISABLED", "disabled_nonzero_data");
        
        // ============================================
        // [REQ_READ_ADDRESS_CHANGE] Tests
        // ============================================
        $display("Testing [REQ_READ_ADDRESS_CHANGE]...");
        
        // read_first_clock_low
        // Ensure clock is low
        @(negedge clk);
        dpra = 0;
        #1;
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: Expected %0h at address %0d, got %0h", 8'h11, 0, dpo);
        end
        
        // read_last_clock_low
        @(negedge clk);
        dpra = DEPTH-1;
        #1;
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: Expected %0h at address %0d, got %0h", 8'h22, DEPTH-1, dpo);
        end
        
        // read_first_clock_high
        @(posedge clk);
        #1;
        dpra = 0;
        #1;
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: Expected %0h at address %0d, got %0h", 8'h11, 0, dpo);
        end
        
        // read_last_clock_high
        @(posedge clk);
        #1;
        dpra = DEPTH-1;
        #1;
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: Expected %0h at address %0d, got %0h", 8'h22, DEPTH-1, dpo);
        end
        
        // ============================================
        // Additional edge case tests
        // ============================================
        
        // Test all addresses with different data patterns
        $display("Testing all addresses with pattern...");
        for (int i = 0; i < DEPTH; i++) begin
            logic [DATA_WIDTH-1:0] test_data;
            test_data = (i * 7 + 13) % 256;
            write_mem(i[ADDR_WIDTH-1:0], test_data);
            check_read(i[ADDR_WIDTH-1:0], test_data, "REQ_WRITE_OPERATION", $sformatf("pattern_write_addr_%0d", i));
        end
        
        // Verify all addresses after pattern writes
        for (int i = 0; i < DEPTH; i++) begin
            logic [DATA_WIDTH-1:0] expected_data;
            expected_data = (i * 7 + 13) % 256;
            check_read(i[ADDR_WIDTH-1:0], expected_data, "REQ_READ_OPERATION", $sformatf("pattern_read_addr_%0d", i));
        end
        
        // Test simultaneous read/write with different addresses
        $display("Testing simultaneous read/write...");
        // Write to address 5 while reading from address 6
        write_mem(5, 8'h55);
        dpra = 6;
        #1;
        // Write to address 6 while reading from address 5
        write_mem(6, 8'h66);
        #1;
        // Verify both
        check_read(5, 8'h55, "REQ_READ_WRITE_INDEPENDENCE", "simultaneous_rw_1");
        check_read(6, 8'h66, "REQ_READ_WRITE_INDEPENDENCE", "simultaneous_rw_2");
        
        // Test write with we=0 doesn't affect read
        $display("Testing write disabled with read...");
        dpra = 7;
        write_mem(7, 8'h77);
        #1;
        // Try to write with we=0
        @(negedge clk);
        we = 0;
        a = 7;
        di = 8'h00;
        @(posedge clk);
        #1;
        // Read should still show original data
        check_read(7, 8'h77, "REQ_WRITE_DISABLED", "disabled_with_read");
        
        // Test rapid address changes
        $display("Testing rapid address changes...");
        for (int i = 0; i < 10; i++) begin
            dpra = i[ADDR_WIDTH-1:0];
            #1;
            // Expected data from pattern writes
            logic [DATA_WIDTH-1:0] expected;
            expected = (i * 7 + 13) % 256;
            if (dpo !== expected) begin
                $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] rapid_change_%0d: Expected %0h, got %0h", i, expected, dpo);
            end
        end
        
        // Test boundary conditions
        $display("Testing boundary conditions...");
        // Write to first and last addresses
        write_mem(0, 8'h01);
        write_mem(DEPTH-1, 8'hFE);
        // Read them back
        check_read(0, 8'h01, "REQ_WRITE_OPERATION", "boundary_first");
        check_read(DEPTH-1, 8'hFE, "REQ_WRITE_OPERATION", "boundary_last");
        
        // Test all ones and all zeros
        write_mem(8, 8'hFF);
        write_mem(9, 8'h00);
        check_read(8, 8'hFF, "REQ_WRITE_OPERATION", "all_ones");
        check_read(9, 8'h00, "REQ_WRITE_OPERATION", "all_zeros");
        
        // Test write enable timing
        $display("Testing write enable timing...");
        // Write with we high for multiple cycles
        @(negedge clk);
        we = 1;
        a = 10;
        di = 8'hAA;
        @(posedge clk);
        #1;
        // Change data while we is still high
        di = 8'hBB;
        @(posedge clk);
        #1;
        we = 0;
        // Should have written BB (last value before we went low)
        check_read(10, 8'hBB, "REQ_WRITE_OPERATION", "we_multiple_cycles");
        
        // Test read during write to same address
        $display("Testing read during write to same address...");
        // Write to address 11
        write_mem(11, 8'h11);
        // Now write to same address while reading
        dpra = 11;
        #1;
        write_mem(11, 8'h22);
        #1;
        // Read should show new value (asynchronous read)
        check_read(11, 8'h22, "REQ_READ_WRITE_INDEPENDENCE", "read_during_write_same_addr");
        
        // Final verification of all addresses
        $display("Final verification...");
        for (int i = 0; i < DEPTH; i++) begin
            logic [DATA_WIDTH-1:0] expected;
            // Calculate expected based on last write to each address
            case (i)
                0: expected = 8'h01;
                1: expected = 8'h00;
                2: expected = 8'hFF;
                3: expected = 8'h33;
                4: expected = 8'h44;
                5: expected = 8'h55;
                6: expected = 8'h66;
                7: expected = 8'h77;
                8: expected = 8'hFF;
                9: expected = 8'h00;
                10: expected = 8'hBB;
                11: expected = 8'h22;
                default: expected = (i * 7 + 13) % 256;
            endcase
            check_read(i[ADDR_WIDTH-1:0], expected, "REQ_READ_OPERATION", $sformatf("final_verify_addr_%0d", i));
        end
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: Testbench timeout - simulation did not complete");
    end

endmodule
