`timescale 1ns/1ps

module tb_REQ_READ_WRITE_INDEPENDENCE;
    // Parameters matching DUT defaults
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;
    
    // DUT signals
    reg clk;
    reg we;
    reg [ADDR_WIDTH-1:0] a;
    reg [ADDR_WIDTH-1:0] dpra;
    reg [DATA_WIDTH-1:0] di;
    wire [DATA_WIDTH-1:0] dpo;
    
    // Testbench variables
    reg [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];
    reg [DATA_WIDTH-1:0] read_data;
    integer i;
    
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
    
    // Clock generation - 10ns period
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to perform write operation
    task write_mem;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] data;
        begin
            @(negedge clk);
            we = 1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            we = 0;
            expected_mem[addr] = data;
        end
    endtask
    
    // Task to check read operation
    task check_read;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] expected_data;
        input [255:0] test_name;
        begin
            dpra = addr;
            #1; // Allow combinational read to settle
            read_data = dpo;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] %s - Read at addr %0d = %0h, expected %0h", 
                       test_name, addr, read_data, expected_data);
            end
        end
    endtask
    
    // Task to check read is not X (for uninitialized memory)
    task check_read_not_x;
        input [ADDR_WIDTH-1:0] addr;
        input [255:0] test_name;
        begin
            dpra = addr;
            #1;
            read_data = dpo;
            if (read_data === 'x) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] %s - Read at addr %0d is X, expected defined value", 
                       test_name, addr);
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
        
        // Initialize expected memory tracking (not DUT memory)
        for (i = 0; i < DEPTH; i = i + 1) begin
            expected_mem[i] = 0;
        end
        
        // Wait for initial settling
        @(negedge clk);
        
        // ============================================
        // Test Scenario 1: write_first_read_last
        // Write to address 0, then read from address 0
        // ============================================
        $display("Testing write_first_read_last scenario...");
        
        // Write data to address 0
        write_mem(4'h0, 8'hA5);
        
        // Read from address 0 - should see written data
        check_read(4'h0, 8'hA5, "write_first_read_last");
        
        // ============================================
        // Test Scenario 2: write_last_read_first
        // Write to address 1, then read from address 1
        // ============================================
        $display("Testing write_last_read_first scenario...");
        
        // Write to address 1
        write_mem(4'h1, 8'h3C);
        
        // Read from address 1 - should see written data
        check_read(4'h1, 8'h3C, "write_last_read_first");
        
        // Write again to address 1 with different data
        write_mem(4'h1, 8'h5A);
        
        // Read again - should see updated data
        check_read(4'h1, 8'h5A, "write_last_read_first_update");
        
        // ============================================
        // Test simultaneous read/write at different addresses
        // ============================================
        $display("Testing simultaneous read/write at different addresses...");
        
        // Setup: Write initial data to address 2
        write_mem(4'h2, 8'h11);
        
        // Simultaneous operation: Write to address 3 while reading from address 2
        @(negedge clk);
        we = 1;
        a = 4'h3;
        di = 8'h22;
        dpra = 4'h2; // Read from address 2 during write to address 3
        @(posedge clk);
        #1;
        we = 0;
        expected_mem[4'h3] = 8'h22;
        
        // Check that read during write returned correct data from address 2
        read_data = dpo;
        if (read_data !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write - Read during write = %0h, expected %0h", 
                   read_data, 8'h11);
        end
        
        // Verify write to address 3 was successful
        check_read(4'h3, 8'h22, "simultaneous_write_verify");
        
        // ============================================
        // Test read independence from write enable
        // ============================================
        $display("Testing read independence from write enable...");
        
        // Write data to address 4
        write_mem(4'h4, 8'h4D);
        
        // Read with we=0 (should still work)
        we = 0;
        check_read(4'h4, 8'h4D, "read_with_we_low");
        
        // Read with we=1 but no write (should still work)
        @(negedge clk);
        we = 1;
        a = 4'h5; // Different address
        di = 8'hFF;
        dpra = 4'h4; // Read from address 4
        @(posedge clk);
        #1;
        we = 0;
        
        // Check that read returned correct data from address 4
        read_data = dpo;
        if (read_data !== 8'h4D) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read with we high - Read = %0h, expected %0h", 
                   read_data, 8'h4D);
        end
        
        // ============================================
        // Test read independence from clock
        // ============================================
        $display("Testing read independence from clock...");
        
        // Write data to address 6
        write_mem(4'h6, 8'h6E);
        
        // Read without clock edge (asynchronous read)
        dpra = 4'h6;
        #1;
        read_data = dpo;
        if (read_data !== 8'h6E) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Asynchronous read - Read = %0h, expected %0h", 
                   read_data, 8'h6E);
        end
        
        // Change read address without clock edge
        dpra = 4'h0; // Previously written address
        #1;
        read_data = dpo;
        if (read_data !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Asynchronous read address change - Read = %0h, expected %0h", 
                   read_data, 8'hA5);
        end
        
        // ============================================
        // Test multiple simultaneous operations
        // ============================================
        $display("Testing multiple simultaneous operations...");
        
        // Write to multiple addresses and read from others
        for (i = 0; i < 4; i = i + 1) begin
            write_mem(i[ADDR_WIDTH-1:0], (i+1)*8'h10);
        end
        
        // Verify all writes
        for (i = 0; i < 4; i = i + 1) begin
            check_read(i[ADDR_WIDTH-1:0], (i+1)*8'h10, "multiple_write_verify");
        end
        
        // ============================================
        // Test boundary addresses
        // ============================================
        $display("Testing boundary addresses...");
        
        // Write to address 0 and max address
        write_mem(4'h0, 8'h01);
        write_mem(4'hF, 8'hF0);
        
        // Read from boundaries
        check_read(4'h0, 8'h01, "boundary_addr_0");
        check_read(4'hF, 8'hF0, "boundary_addr_max");
        
        // ============================================
        // Test data width boundaries
        // ============================================
        $display("Testing data width boundaries...");
        
        // Write min and max data values
        write_mem(4'h7, 8'h00);
        write_mem(4'h8, 8'hFF);
        
        // Read back min and max data values
        check_read(4'h7, 8'h00, "data_min");
        check_read(4'h8, 8'hFF, "data_max");
        
        // ============================================
        // Test rapid consecutive operations
        // ============================================
        $display("Testing rapid consecutive operations...");
        
        // Perform multiple write-read cycles
        for (i = 0; i < 8; i = i + 1) begin
            write_mem(i[ADDR_WIDTH-1:0], i[ADDR_WIDTH-1:0]);
            check_read(i[ADDR_WIDTH-1:0], i[ADDR_WIDTH-1:0], "rapid_cycle");
        end
        
        // ============================================
        // Test uninitialized memory read (should not be X)
        // ============================================
        $display("Testing uninitialized memory read...");
        
        // Read from address 9 which was never written
        check_read_not_x(4'h9, "uninitialized_read");
        
        // ============================================
        // Final verification of all written data
        // ============================================
        $display("Final verification of all written data...");
        
        // Verify all addresses that were written
        check_read(4'h0, 8'h01, "final_check_0");
        check_read(4'h1, 8'h5A, "final_check_1");
        check_read(4'h2, 8'h11, "final_check_2");
        check_read(4'h3, 8'h22, "final_check_3");
        check_read(4'h4, 8'h4D, "final_check_4");
        check_read(4'h6, 8'h6E, "final_check_6");
        check_read(4'h7, 8'h00, "final_check_7");
        check_read(4'h8, 8'hFF, "final_check_8");
        check_read(4'hF, 8'hF0, "final_check_F");
        
        // Test complete
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Test timeout - simulation did not complete");
    end
    
endmodule
