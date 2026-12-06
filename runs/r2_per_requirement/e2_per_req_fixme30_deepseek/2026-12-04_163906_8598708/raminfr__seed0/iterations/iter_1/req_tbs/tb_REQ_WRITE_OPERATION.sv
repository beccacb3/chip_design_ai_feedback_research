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
    
    // Expected memory model
    logic [DATA_WIDTH-1:0] expected_mem [DEPTH];
    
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
        
        // Update expected memory
        expected_mem[write_addr] = write_data;
        
        // Deassert write enable
        we = 0;
    endtask
    
    // Task to verify read value
    task automatic check_read(
        input [ADDR_WIDTH-1:0] read_addr,
        input [DATA_WIDTH-1:0] expected_data,
        input string test_name
    );
        @(negedge clk);
        we = 0;
        dpra = read_addr;
        @(negedge clk);
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Address %0d expected %0h, got %0h", 
                   test_name, read_addr, expected_data, dpo);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize expected memory to unknown
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 'x;
        end
        
        // Wait for initialization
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
        check_read(1, 8'h11, "data_corruption_check");
        
        // Verify address 2 still has correct data
        check_read(2, 8'h22, "data_corruption_check");
        
        // Verify first address still has correct data
        check_read(0, 8'hA5, "data_corruption_check");
        
        // Verify last address still has correct data
        check_read(DEPTH-1, 8'h5A, "data_corruption_check");
        
        // Test write with we=0 (should not write)
        // First initialize address 3 with known data
        write_and_check(3, 8'h55, "init_addr_3");
        
        // Now attempt write with we=0
        @(negedge clk);
        we = 0;
        a = 3;
        di = 8'h99;
        dpra = 3;
        @(posedge clk);
        @(negedge clk);
        if (dpo !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write occurred when we=0: Address 3 expected 0x55, got %0h", dpo);
        end
        
        // Test write to all addresses with different data
        for (int i = 0; i < DEPTH; i++) begin
            write_and_check(i, i[7:0], $sformatf("write_all_addr_%0d", i));
        end
        
        // Final verification of all addresses
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, i[7:0], $sformatf("final_verify_addr_%0d", i));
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
