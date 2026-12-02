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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to perform write operation
    task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            we = 0;
        end
    endtask
    
    // Task to check read output
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected, input string req_id, input string scenario);
        begin
            dpra = addr;
            #1; // Allow combinational read to settle
            if (dpo !== expected) begin
                $fatal(1, "FAIL [%s] %s: Expected %0h at address %0d, got %0h", req_id, scenario, expected, addr, dpo);
            end
        end
    endtask
    
    // Task to verify write operation
    task verify_write(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data, input string req_id, input string scenario);
        begin
            write_mem(addr, data);
            // Verify write by reading back
            check_read(addr, data, req_id, scenario);
        end
    endtask
    
    // Task to verify write disabled
    task verify_write_disabled(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data, input string req_id, input string scenario);
        begin
            // First write known data
            write_mem(addr, data);
            
            // Attempt write with we=0
            @(negedge clk);
            we = 0;
            a = addr;
            di = ~data; // Different data
            @(posedge clk);
            #1;
            we = 0;
            
            // Verify memory unchanged
            check_read(addr, data, req_id, scenario);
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
        #20;
        
        // Test [REQ_WRITE_OPERATION] and [REQ_READ_OPERATION]
        // Write and read first address
        verify_write(0, 8'hA5, "REQ_WRITE_OPERATION", "write_first_address");
        check_read(0, 8'hA5, "REQ_READ_OPERATION", "read_first_address");
        
        // Write and read last address
        verify_write(DEPTH-1, 8'h5A, "REQ_WRITE_OPERATION", "write_last_address");
        check_read(DEPTH-1, 8'h5A, "REQ_READ_OPERATION", "read_last_address");
        
        // Write and read zero data
        verify_write(1, 8'h00, "REQ_WRITE_OPERATION", "write_zero_data");
        check_read(1, 8'h00, "REQ_READ_OPERATION", "read_zero_data");
        
        // Write and read nonzero data
        verify_write(2, 8'hFF, "REQ_WRITE_OPERATION", "write_nonzero_data");
        check_read(2, 8'hFF, "REQ_READ_OPERATION", "read_nonzero_data");
        
        // Test [REQ_READ_WRITE_INDEPENDENCE]
        // Write first, read last simultaneously
        write_mem(0, 8'h11);
        @(negedge clk);
        we = 1;
        a = 0;
        di = 8'h22;
        dpra = DEPTH-1;
        @(posedge clk);
        #1;
        we = 0;
        if (dpo !== 8'h5A) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE] write_first_read_last: Expected %0h at address %0d, got %0h", 8'h5A, DEPTH-1, dpo);
        end
        // Verify write completed
        check_read(0, 8'h22, "REQ_READ_WRITE_INDEPENDENCE", "write_first_read_last");
        
        // Write last, read first simultaneously
        write_mem(DEPTH-1, 8'h33);
        @(negedge clk);
        we = 1;
        a = DEPTH-1;
        di = 8'h44;
        dpra = 0;
        @(posedge clk);
        #1;
        we = 0;
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE] write_last_read_first: Expected %0h at address %0d, got %0h", 8'h22, 0, dpo);
        end
        // Verify write completed
        check_read(DEPTH-1, 8'h44, "REQ_READ_WRITE_INDEPENDENCE", "write_last_read_first");
        
        // Test [REQ_WRITE_DISABLED]
        verify_write_disabled(3, 8'h77, "REQ_WRITE_DISABLED", "disabled_zero_data");
        verify_write_disabled(4, 8'h88, "REQ_WRITE_DISABLED", "disabled_nonzero_data");
        
        // Test [REQ_READ_ADDRESS_CHANGE]
        // Setup known data
        write_mem(0, 8'h01);
        write_mem(DEPTH-1, 8'h02);
        
        // Read first address with clock low
        dpra = 0;
        #1;
        if (dpo !== 8'h01) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: Expected %0h, got %0h", 8'h01, dpo);
        end
        
        // Read last address with clock low
        dpra = DEPTH-1;
        #1;
        if (dpo !== 8'h02) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: Expected %0h, got %0h", 8'h02, dpo);
        end
        
        // Read first address with clock high
        @(posedge clk);
        #1;
        dpra = 0;
        #1;
        if (dpo !== 8'h01) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: Expected %0h, got %0h", 8'h01, dpo);
        end
        
        // Read last address with clock high
        dpra = DEPTH-1;
        #1;
        if (dpo !== 8'h02) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: Expected %0h, got %0h", 8'h02, dpo);
        end
        
        // Additional edge cases
        // Write to all addresses and verify
        for (int i = 0; i < DEPTH; i++) begin
            verify_write(i, i[7:0], "REQ_WRITE_OPERATION", "write_all_addresses");
        end
        
        // Verify all addresses
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, i[7:0], "REQ_READ_OPERATION", "read_all_addresses");
        end
        
        // Test simultaneous read/write at same address (write should take effect)
        write_mem(5, 8'hAA);
        @(negedge clk);
        we = 1;
        a = 5;
        di = 8'hBB;
        dpra = 5;
        @(posedge clk);
        #1;
        we = 0;
        // Read should show new data (asynchronous read reflects updated memory)
        if (dpo !== 8'hBB) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE] same_address_read_write: Expected %0h, got %0h", 8'hBB, dpo);
        end
        // After write, read should show new data
        check_read(5, 8'hBB, "REQ_WRITE_OPERATION", "same_address_write_verify");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
