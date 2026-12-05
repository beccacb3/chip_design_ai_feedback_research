`timescale 1ns/1ps

module tb_REQ_READ_ADDRESS_CHANGE;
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
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo mismatch at addr1=%0d, expected=%0d, got=%0d", 
                       scenario, addr1, mem_ref[addr1], dpo);
            end
            
            // Change read address to addr2 and verify without clock edge
            dpra = addr2;
            #1; // Small delay to allow combinational logic to settle
            if (dpo !== mem_ref[addr2]) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo mismatch at addr2=%0d, expected=%0d, got=%0d", 
                       scenario, addr2, mem_ref[addr2], dpo);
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
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid change: initial addr mismatch");
        end
        
        // Rapid sequential changes
        for (int i = 1; i < depth; i++) begin
            dpra = i[addr_width-1:0];
            #1;
            if (dpo !== mem_ref[i]) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid change: addr=%0d, expected=%0d, got=%0d", 
                       i, mem_ref[i], dpo);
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
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read during write: expected old value %0d, got %0d", 
                   mem_ref[5], dpo);
        end
        
        // Complete the write
        @(posedge clk);
        #1;
        mem_ref[5] = 8'hA5;
        
        // Verify read after write
        if (dpo !== mem_ref[5]) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read after write: expected %0d, got %0d", 
                   mem_ref[5], dpo);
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
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] sequential: addr=%0d, expected=%0d, got=%0d", 
                       i, mem_ref[i], dpo);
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
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock edge: addr=0, expected=%0d, got=%0d", 
                   mem_ref[0], dpo);
        end
        
        // Change address and verify without any clock edge
        dpra = 1;
        #1;
        if (dpo !== mem_ref[1]) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock edge: addr=1, expected=%0d, got=%0d", 
                   mem_ref[1], dpo);
        end
        
        dpra = 2;
        #1;
        if (dpo !== mem_ref[2]) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock edge: addr=2, expected=%0d, got=%0d", 
                   mem_ref[2], dpo);
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Test timeout");
    end

endmodule
