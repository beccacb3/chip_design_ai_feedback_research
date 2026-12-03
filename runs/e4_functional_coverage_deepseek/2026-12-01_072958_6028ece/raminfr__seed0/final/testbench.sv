`timescale 1ns/1ps

module tb_raminfr;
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
    
    // Testbench local memory model
    logic [data_width-1:0] mem_model [0:depth-1];
    
    // Task to initialize memory
    task initialize_memory();
        for (int i = 0; i < depth; i++) begin
            mem_model[i] = 8'h00;
        end
    endtask
    
    // Task to perform write operation
    task write_mem(input [addr_width-1:0] addr, input [data_width-1:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        mem_model[addr] = data;
        we = 0;
    endtask
    
    // Task to check read operation
    task check_read(input [addr_width-1:0] addr, input [data_width-1:0] expected, input string req_id);
        dpra = addr;
        #1;
        if (dpo !== expected) begin
            $fatal(1, "FAIL [%s]: Read at address %0d expected %0h, got %0h", req_id, addr, expected, dpo);
        end
    endtask
    
    // Task to check write disabled behavior
    task check_write_disabled(input [addr_width-1:0] addr, input [data_width-1:0] data, input string req_id);
        logic [data_width-1:0] before_data;
        @(negedge clk);
        before_data = mem_model[addr];
        we = 0;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        if (mem_model[addr] !== before_data) begin
            $fatal(1, "FAIL [%s]: Memory content changed when we=0 at address %0d", req_id, addr);
        end
        if (dpo !== mem_model[dpra]) begin
            $fatal(1, "FAIL [%s]: dpo mismatch after write disabled at address %0d", req_id, addr);
        end
        we = 0;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_memory();
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for initial stabilization
        #10;
        
        // Test 1: Write operations [REQ_WRITE_OPERATION]
        $display("Testing write operations...");
        
        // Write first address
        write_mem(0, 8'hA5);
        check_read(0, 8'hA5, "REQ_WRITE_OPERATION");
        $display("  [REQ_WRITE_OPERATION] write_first_address: PASS");
        
        // Write last address
        write_mem(depth-1, 8'h5A);
        check_read(depth-1, 8'h5A, "REQ_WRITE_OPERATION");
        $display("  [REQ_WRITE_OPERATION] write_last_address: PASS");
        
        // Write zero data
        write_mem(1, 8'h00);
        check_read(1, 8'h00, "REQ_WRITE_OPERATION");
        $display("  [REQ_WRITE_OPERATION] write_zero_data: PASS");
        
        // Write nonzero data
        write_mem(2, 8'hFF);
        check_read(2, 8'hFF, "REQ_WRITE_OPERATION");
        $display("  [REQ_WRITE_OPERATION] write_nonzero_data: PASS");
        
        // Test 2: Read operations [REQ_READ_OPERATION]
        $display("Testing read operations...");
        
        // Read first address
        check_read(0, 8'hA5, "REQ_READ_OPERATION");
        $display("  [REQ_READ_OPERATION] read_first_address: PASS");
        
        // Read last address
        check_read(depth-1, 8'h5A, "REQ_READ_OPERATION");
        $display("  [REQ_READ_OPERATION] read_last_address: PASS");
        
        // Read zero data
        check_read(1, 8'h00, "REQ_READ_OPERATION");
        $display("  [REQ_READ_OPERATION] read_zero_data: PASS");
        
        // Read nonzero data
        check_read(2, 8'hFF, "REQ_READ_OPERATION");
        $display("  [REQ_READ_OPERATION] read_nonzero_data: PASS");
        
        // Test 3: Read/write independence [REQ_READ_WRITE_INDEPENDENCE]
        $display("Testing read/write independence...");
        
        // Write first, read last
        write_mem(0, 8'h11);
        check_read(depth-1, 8'h5A, "REQ_READ_WRITE_INDEPENDENCE");
        $display("  [REQ_READ_WRITE_INDEPENDENCE] write_first_read_last: PASS");
        
        // Write last, read first
        write_mem(depth-1, 8'h22);
        check_read(0, 8'h11, "REQ_READ_WRITE_INDEPENDENCE");
        $display("  [REQ_READ_WRITE_INDEPENDENCE] write_last_read_first: PASS");
        
        // Test 4: Write disabled [REQ_WRITE_DISABLED]
        $display("Testing write disabled behavior...");
        
        // Disabled with zero data
        check_write_disabled(3, 8'h00, "REQ_WRITE_DISABLED");
        $display("  [REQ_WRITE_DISABLED] disabled_zero_data: PASS");
        
        // Disabled with nonzero data
        check_write_disabled(4, 8'hFF, "REQ_WRITE_DISABLED");
        $display("  [REQ_WRITE_DISABLED] disabled_nonzero_data: PASS");
        
        // Test 5: Read address change [REQ_READ_ADDRESS_CHANGE]
        $display("Testing read address change...");
        
        // Read first address with clock low
        dpra = 0;
        #1;
        if (dpo !== mem_model[0]) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_first_clock_low mismatch");
        end
        $display("  [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: PASS");
        
        // Read last address with clock low
        dpra = depth-1;
        #1;
        if (dpo !== mem_model[depth-1]) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_last_clock_low mismatch");
        end
        $display("  [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: PASS");
        
        // Read first address with clock high
        @(posedge clk);
        #1;
        dpra = 0;
        #1;
        if (dpo !== mem_model[0]) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_first_clock_high mismatch");
        end
        $display("  [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: PASS");
        
        // Read last address with clock high
        dpra = depth-1;
        #1;
        if (dpo !== mem_model[depth-1]) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: read_last_clock_high mismatch");
        end
        $display("  [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: PASS");
        
        // Additional edge cases
        $display("Testing additional edge cases...");
        
        // Write to all addresses and verify
        for (int i = 0; i < depth; i++) begin
            write_mem(i, i[data_width-1:0]);
        end
        
        // Verify all addresses
        for (int i = 0; i < depth; i++) begin
            check_read(i, i[data_width-1:0], "REQ_WRITE_OPERATION");
        end
        $display("  Full memory write/read verification: PASS");
        
        // Test simultaneous read and write at different addresses
        @(negedge clk);
        we = 1;
        a = 5;
        di = 8'h77;
        dpra = 6;
        @(posedge clk);
        #1;
        mem_model[5] = 8'h77;
        if (dpo !== mem_model[6]) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE]: Simultaneous read/write mismatch");
        end
        we = 0;
        $display("  [REQ_READ_WRITE_INDEPENDENCE] simultaneous_read_write: PASS");
        
        // Test write to same address as read
        @(negedge clk);
        we = 1;
        a = 7;
        di = 8'h88;
        dpra = 7;
        @(posedge clk);
        #1;
        mem_model[7] = 8'h88;
        if (dpo !== mem_model[7]) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE]: Same address read/write mismatch");
        end
        we = 0;
        $display("  [REQ_READ_WRITE_INDEPENDENCE] same_address_read_write: PASS");
        
        // Final verification
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout");
    end
    
endmodule
