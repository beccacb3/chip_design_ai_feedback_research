module tb_REQ_WRITE_OPERATION;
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
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Expected data %0h at address %0d, got %0h", 
                   test_name, write_data, write_addr, dpo);
        end
        
        // Deassert write enable
        we = 0;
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
        @(negedge clk);
        we = 0;
        dpra = 1;
        @(negedge clk);
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data corruption: Address 1 expected 0x11, got %0h", dpo);
        end
        
        // Verify address 2 still has correct data
        dpra = 2;
        @(negedge clk);
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data corruption: Address 2 expected 0x22, got %0h", dpo);
        end
        
        // Verify first address still has correct data
        dpra = 0;
        @(negedge clk);
        if (dpo !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data corruption: Address 0 expected 0xA5, got %0h", dpo);
        end
        
        // Verify last address still has correct data
        dpra = DEPTH-1;
        @(negedge clk);
        if (dpo !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data corruption: Last address expected 0x5A, got %0h", dpo);
        end
        
        // Test write with we=0 (should not write)
        @(negedge clk);
        we = 0;
        a = 3;
        di = 8'h99;
        dpra = 3;
        @(posedge clk);
        @(negedge clk);
        if (dpo !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write occurred when we=0: Address 3 expected 0x00, got %0h", dpo);
        end
        
        // Test write to all addresses with different data
        for (int i = 0; i < DEPTH; i++) begin
            write_and_check(i, i[7:0], $sformatf("write_all_addr_%0d", i));
        end
        
        // Final verification of all addresses
        for (int i = 0; i < DEPTH; i++) begin
            @(negedge clk);
            we = 0;
            dpra = i;
            @(negedge clk);
            if (dpo !== i[7:0]) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final verification failed at address %0d: expected %0h, got %0h", 
                       i, i[7:0], dpo);
            end
        end
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test timeout");
    end

endmodule
