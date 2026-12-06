module tb_REQ_READ_OPERATION;
    // DUT parameters
    parameter ADDR_WIDTH = 4;
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;
    
    // Testbench signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    logic [DATA_WIDTH-1:0] dpo;
    
    // Expected memory model
    logic [DATA_WIDTH-1:0] mem [DEPTH];
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Task to write data
    task write_data(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1'b1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            we = 1'b0;
            mem[addr] = data;
        end
    endtask
    
    // Task to check read operation
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
        begin
            @(negedge clk);
            dpra = addr;
            #1; // Small delay to avoid race
            if (dpo !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read mismatch at address %0d: expected %0d, got %0d", 
                       addr, expected, dpo);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 1'b0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize memory model
        for (int i = 0; i < DEPTH; i++) begin
            mem[i] = 0;
        end
        
        // Wait for reset/initialization
        @(negedge clk);
        
        // Test 1: read_first_address (address 0)
        // Write known data to address 0
        write_data(0, 8'hA5);
        // Read from address 0
        check_read(0, 8'hA5);
        
        // Test 2: read_last_address (address DEPTH-1)
        // Write known data to last address
        write_data(DEPTH-1, 8'h5A);
        // Read from last address
        check_read(DEPTH-1, 8'h5A);
        
        // Test 3: read_zero_data
        // Write zero data to address 5
        write_data(5, 8'h00);
        // Read zero data
        check_read(5, 8'h00);
        
        // Test 4: read_nonzero_data
        // Write non-zero data to address 10
        write_data(10, 8'hFF);
        // Read non-zero data
        check_read(10, 8'hFF);
        
        // Additional test: verify continuous availability (asynchronous read)
        // Write data, then change read address without clock edge
        write_data(3, 8'h3C);
        @(negedge clk);
        dpra = 3;
        #1;
        if (dpo !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Asynchronous read failed at address 3: expected %0d, got %0d", 
                   8'h3C, dpo);
        end
        
        // Test reading multiple addresses in sequence
        write_data(1, 8'h11);
        write_data(2, 8'h22);
        write_data(3, 8'h33);
        
        check_read(1, 8'h11);
        check_read(2, 8'h22);
        check_read(3, 8'h33);
        
        // Test that read is independent of write enable
        @(negedge clk);
        we = 1'b1;
        a = 7;
        di = 8'h77;
        dpra = 1; // Read from address 1 while writing to address 7
        #1;
        if (dpo !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Read during write failed: expected %0d, got %0d", 
                   8'h11, dpo);
        end
        @(posedge clk);
        #1;
        we = 1'b0;
        mem[7] = 8'h77;
        
        // Verify the write actually happened
        check_read(7, 8'h77);
        
        // Test boundary conditions
        // Write to all addresses and verify
        for (int i = 0; i < DEPTH; i++) begin
            write_data(i, i[7:0]);
        end
        
        // Read all addresses and verify
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, i[7:0]);
        end
        
        // Test simultaneous read/write at different addresses
        @(negedge clk);
        we = 1'b1;
        a = 12;
        di = 8'hCC;
        dpra = 5; // Read from address 5 (contains 0x05)
        #1;
        if (dpo !== 8'h05) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Simultaneous read/write failed: expected %0d, got %0d", 
                   8'h05, dpo);
        end
        @(posedge clk);
        #1;
        we = 1'b0;
        mem[12] = 8'hCC;
        
        // Verify the write
        check_read(12, 8'hCC);
        
        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout");
    end
    
endmodule
