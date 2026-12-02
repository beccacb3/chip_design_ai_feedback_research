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
        #1; // Allow combinational path to settle
        if (dpo !== expected) begin
            $fatal(1, "FAIL [%s] %s: Expected %0h at address %0d, got %0h", req_id, scenario, expected, addr, dpo);
        end
    endtask
    
    // Task to initialize memory with known values
    task init_memory();
        // Write known values to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            write_mem(i[ADDR_WIDTH-1:0], (i * 3 + 1) & ((1 << DATA_WIDTH) - 1));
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
        
        // Initialize memory with known values
        init_memory();
        
        // ============================================================
        // [REQ_WRITE_OPERATION] Tests
        // ============================================================
        $display("Testing [REQ_WRITE_OPERATION]...");
        
        // Write to first address
        write_mem(0, 8'hA5);
        check_read(0, 8'hA5, "REQ_WRITE_OPERATION", "write_first_address");
        
        // Write to last address
        write_mem(DEPTH-1, 8'h5A);
        check_read(DEPTH-1, 8'h5A, "REQ_WRITE_OPERATION", "write_last_address");
        
        // Write zero data
        write_mem(1, 8'h00);
        check_read(1, 8'h00, "REQ_WRITE_OPERATION", "write_zero_data");
        
        // Write non-zero data
        write_mem(2, 8'hFF);
        check_read(2, 8'hFF, "REQ_WRITE_OPERATION", "write_nonzero_data");
        
        // ============================================================
        // [REQ_READ_OPERATION] Tests
        // ============================================================
        $display("Testing [REQ_READ_OPERATION]...");
        
        // Read first address (previously written)
        check_read(0, 8'hA5, "REQ_READ_OPERATION", "read_first_address");
        
        // Read last address (previously written)
        check_read(DEPTH-1, 8'h5A, "REQ_READ_OPERATION", "read_last_address");
        
        // Read zero data (previously written)
        check_read(1, 8'h00, "REQ_READ_OPERATION", "read_zero_data");
        
        // Read non-zero data (previously written)
        check_read(2, 8'hFF, "REQ_READ_OPERATION", "read_nonzero_data");
        
        // ============================================================
        // [REQ_READ_WRITE_INDEPENDENCE] Tests
        // ============================================================
        $display("Testing [REQ_READ_WRITE_INDEPENDENCE]...");
        
        // Write to first address while reading last address
        dpra = DEPTH-1;
        write_mem(0, 8'h11);
        #1;
        if (dpo !== 8'h5A) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE] write_first_read_last: Expected %0h at address %0d, got %0h", 8'h5A, DEPTH-1, dpo);
        end
        
        // Write to last address while reading first address
        dpra = 0;
        write_mem(DEPTH-1, 8'h22);
        #1;
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE] write_last_read_first: Expected %0h at address %0d, got %0h", 8'h11, 0, dpo);
        end
        
        // ============================================================
        // [REQ_WRITE_DISABLED] Tests
        // ============================================================
        $display("Testing [REQ_WRITE_DISABLED]...");
        
        // Disable write with zero data
        dpra = 3;
        write_mem(3, 8'h33); // First write known value
        #1;
        // Now try to write with we=0
        @(negedge clk);
        we = 0;
        a = 3;
        di = 8'h00;
        @(posedge clk);
        #1;
        we = 0;
        check_read(3, 8'h33, "REQ_WRITE_DISABLED", "disabled_zero_data");
        
        // Disable write with non-zero data
        dpra = 4;
        write_mem(4, 8'h44); // First write known value
        #1;
        // Now try to write with we=0
        @(negedge clk);
        we = 0;
        a = 4;
        di = 8'hFF;
        @(posedge clk);
        #1;
        we = 0;
        check_read(4, 8'h44, "REQ_WRITE_DISABLED", "disabled_nonzero_data");
        
        // ============================================================
        // [REQ_READ_ADDRESS_CHANGE] Tests
        // ============================================================
        $display("Testing [REQ_READ_ADDRESS_CHANGE]...");
        
        // Read first address with clock low
        @(negedge clk);
        dpra = 0;
        #1;
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: Expected %0h at address %0d, got %0h", 8'h11, 0, dpo);
        end
        
        // Read last address with clock low
        @(negedge clk);
        dpra = DEPTH-1;
        #1;
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: Expected %0h at address %0d, got %0h", 8'h22, DEPTH-1, dpo);
        end
        
        // Read first address with clock high
        @(posedge clk);
        #1;
        dpra = 0;
        #1;
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: Expected %0h at address %0d, got %0h", 8'h11, 0, dpo);
        end
        
        // Read last address with clock high
        @(posedge clk);
        #1;
        dpra = DEPTH-1;
        #1;
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: Expected %0h at address %0d, got %0h", 8'h22, DEPTH-1, dpo);
        end
        
        // ============================================================
        // Additional edge case: Read address change during write
        // ============================================================
        $display("Testing read address change during write...");
        
        // Write to address 5 while changing read address
        write_mem(5, 8'h55);
        @(negedge clk);
        dpra = 5;
        #1;
        if (dpo !== 8'h55) begin
            $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE] read_during_write: Expected %0h at address %0d, got %0h", 8'h55, 5, dpo);
        end
        
        // Test all addresses have correct data after all operations
        $display("Verifying all memory contents...");
        for (int i = 0; i < DEPTH; i++) begin
            logic [DATA_WIDTH-1:0] expected;
            case (i)
                0: expected = 8'h11;
                1: expected = 8'h00;
                2: expected = 8'hFF;
                3: expected = 8'h33;
                4: expected = 8'h44;
                5: expected = 8'h55;
                DEPTH-1: expected = 8'h22;
                default: expected = (i * 3 + 1) & ((1 << DATA_WIDTH) - 1);
            endcase
            check_read(i[ADDR_WIDTH-1:0], expected, "REQ_READ_OPERATION", $sformatf("verify_address_%0d", i));
        end
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout - simulation did not complete");
    end

endmodule
