`timescale 1ns/1ps

module tb_REQ_WRITE_DISABLED;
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
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory content mismatch at address %0d: expected %0d, got %0d", 
                       addr, expected, dpo);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Testbench timeout");
    end

endmodule
