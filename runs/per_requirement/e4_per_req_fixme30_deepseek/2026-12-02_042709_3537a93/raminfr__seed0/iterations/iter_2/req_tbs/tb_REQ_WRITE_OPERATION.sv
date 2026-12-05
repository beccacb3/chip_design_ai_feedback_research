`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    // DUT interface parameters
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    // DUT signals
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // Testbench variables
    logic [data_width-1:0] expected_mem [depth];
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
    
    // Task to perform write and verify
    task automatic do_write(
        input [addr_width-1:0] write_addr,
        input [data_width-1:0] write_data,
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
        #10;  // Increased delay for output to settle
        
        // Check write operation
        if (dpo !== write_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Write to address %0d failed. Expected %0d, got %0d", 
                   test_name, write_addr, write_data, dpo);
        end
        
        // Update expected memory
        expected_mem[write_addr] = write_data;
        
        // Deassert write enable
        @(negedge clk);
        we = 0;
        test_count++;
    endtask
    
    // Task to verify read after write
    task automatic verify_read(
        input [addr_width-1:0] read_addr,
        input [data_width-1:0] expected_data,
        input string test_name
    );
        @(negedge clk);
        we = 0;
        dpra = read_addr;
        #10;  // Increased delay for combinational read to settle
        
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Read from address %0d failed. Expected %0d, got %0d", 
                   test_name, read_addr, expected_data, dpo);
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize expected memory
        for (int i = 0; i < depth; i++) begin
            expected_mem[i] = 0;
        end
        
        // Wait for initialization
        @(negedge clk);
        
        // Test 1: write_first_address
        $display("Testing write_first_address...");
        do_write(0, 8'hA5, "write_first_address");
        verify_read(0, 8'hA5, "write_first_address");
        
        // Test 2: write_last_address
        $display("Testing write_last_address...");
        do_write(depth-1, 8'h5A, "write_last_address");
        verify_read(depth-1, 8'h5A, "write_last_address");
        
        // Test 3: write_zero_data
        $display("Testing write_zero_data...");
        do_write(5, 8'h00, "write_zero_data");
        verify_read(5, 8'h00, "write_zero_data");
        
        // Test 4: write_nonzero_data
        $display("Testing write_nonzero_data...");
        do_write(10, 8'hFF, "write_nonzero_data");
        verify_read(10, 8'hFF, "write_nonzero_data");
        
        // Additional verification: write multiple addresses and verify independence
        $display("Testing multiple writes...");
        for (int i = 0; i < depth; i = i + 4) begin
            do_write(i, i[data_width-1:0], "multiple_writes");
        end
        
        // Verify all written addresses
        for (int i = 0; i < depth; i = i + 4) begin
            verify_read(i, i[data_width-1:0], "multiple_writes_verify");
        end
        
        // Verify that writing to one address doesn't affect others
        $display("Testing write isolation...");
        do_write(3, 8'h11, "write_isolation");
        verify_read(0, 8'hA5, "write_isolation_check_first");
        verify_read(depth-1, 8'h5A, "write_isolation_check_last");
        verify_read(5, 8'h00, "write_isolation_check_zero");
        verify_read(10, 8'hFF, "write_isolation_check_nonzero");
        
        // Test write with we=0 (should not write)
        $display("Testing write disabled...");
        @(negedge clk);
        we = 0;
        a = 7;
        di = 8'h77;
        dpra = 7;
        @(posedge clk);
        #10;
        if (dpo !== expected_mem[7]) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_disabled: Write occurred when we=0");
        end
        test_count++;
        
        // Test consecutive writes to same address
        $display("Testing consecutive writes...");
        do_write(2, 8'h12, "consecutive_write_1");
        do_write(2, 8'h34, "consecutive_write_2");
        verify_read(2, 8'h34, "consecutive_write_verify");
        
        // Test write to all addresses with different data
        $display("Testing full memory write...");
        for (int i = 0; i < depth; i++) begin
            do_write(i, (i * 3) % 256, "full_memory_write");
        end
        
        // Verify full memory
        for (int i = 0; i < depth; i++) begin
            verify_read(i, (i * 3) % 256, "full_memory_verify");
        end
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test timeout");
    end

endmodule
