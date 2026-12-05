`timescale 1ns/1ps

module tb_REQ_WRITE_DISABLED;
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
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Read mismatch at addr %0d: expected %0d, got %0d", 
                   scenario, addr, expected, dpo);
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
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Memory changed when we=0 at addr %0d: expected %0d, got %0d", 
                   scenario, addr, expected_data, dpo);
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
        $finish;
    end
    
endmodule
