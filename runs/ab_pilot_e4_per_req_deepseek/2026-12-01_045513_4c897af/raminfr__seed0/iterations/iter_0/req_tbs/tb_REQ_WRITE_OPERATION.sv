`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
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
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write to address %0d with data %0h failed. Expected %0h, got %0h", 
                   write_addr, write_data, write_data, dpo);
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
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read from address %0d failed. Expected %0h, got %0h", 
                   read_addr, expected_data, dpo);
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
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write occurred when we=0. Expected %0h, got %0h", 
                   old_data, dpo);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout");
    end

endmodule
