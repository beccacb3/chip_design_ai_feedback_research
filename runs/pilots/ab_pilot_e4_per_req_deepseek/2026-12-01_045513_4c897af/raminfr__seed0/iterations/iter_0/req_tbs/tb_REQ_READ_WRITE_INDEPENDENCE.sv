`timescale 1ns/1ps

module tb_REQ_READ_WRITE_INDEPENDENCE;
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
    integer test_num = 0;
    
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
    
    // Task to perform a write operation
    task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1;
            a = addr;
            di = data;
            @(posedge clk);
            #1; // Small delay to ensure write completes
            we = 0;
        end
    endtask
    
    // Task to check read output
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected, input string scenario);
        begin
            dpra = addr;
            #1; // Allow combinational read to settle
            if (dpo !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] %s: Read at addr %0d = %0h, expected %0h", 
                       scenario, addr, dpo, expected);
            end
        end
    endtask
    
    // Task to initialize memory with known values
    task init_memory();
        integer i;
        begin
            // Initialize all memory locations with known values
            for (i = 0; i < DEPTH; i = i + 1) begin
                write_mem(i[ADDR_WIDTH-1:0], (i * 3) % 256);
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
        
        // Wait for reset/initialization
        #20;
        
        // Initialize memory with known values
        init_memory();
        
        // Test 1: write_first_read_last
        // Write to address 5, then read from address 5 (should see new data)
        test_num = 1;
        $display("Test %0d: write_first_read_last - write then read same address", test_num);
        write_mem(5, 8'hA5);
        check_read(5, 8'hA5, "write_first_read_last");
        
        // Test 2: write_last_read_first
        // Read from address 3 (should see old data), then write to address 3
        test_num = 2;
        $display("Test %0d: write_last_read_first - read then write same address", test_num);
        check_read(3, 8'h09, "write_last_read_first"); // (3*3)%256 = 9
        write_mem(3, 8'h3C);
        
        // Test 3: Simultaneous read and write at different addresses
        test_num = 3;
        $display("Test %0d: Simultaneous read/write at different addresses", test_num);
        // Write to address 7 while reading from address 5
        @(negedge clk);
        we = 1;
        a = 7;
        di = 8'h77;
        dpra = 5;
        @(posedge clk);
        #1;
        we = 0;
        // Check that read address 5 still shows old data (A5)
        if (dpo !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write: Read at addr 5 = %0h, expected A5", dpo);
        end
        // Now verify write to address 7 took effect
        check_read(7, 8'h77, "Simultaneous read/write");
        
        // Test 4: Read independence from we signal
        test_num = 4;
        $display("Test %0d: Read independence from write enable", test_num);
        // Set we high but don't write (hold address stable)
        @(negedge clk);
        we = 1;
        a = 5;
        di = 8'hFF; // Different data
        dpra = 3;   // Read from address 3 (should still be 3C from test 2)
        @(posedge clk);
        #1;
        // Check that read is unaffected by we
        if (dpo !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read independence from we: Read at addr 3 = %0h, expected 3C", dpo);
        end
        we = 0;
        
        // Test 5: Read independence from clock (asynchronous read)
        test_num = 5;
        $display("Test %0d: Read independence from clock", test_num);
        // Change read address without clock edge
        dpra = 7;
        #1;
        if (dpo !== 8'h77) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read independence from clock: Read at addr 7 = %0h, expected 77", dpo);
        end
        
        // Test 6: Multiple simultaneous operations
        test_num = 6;
        $display("Test %0d: Multiple simultaneous operations", test_num);
        // Write to multiple addresses while reading
        for (integer i = 0; i < 4; i = i + 1) begin
            @(negedge clk);
            we = 1;
            a = i + 10;
            di = 8'h10 + i;
            dpra = i + 10; // Read from write address (should see old data)
            @(posedge clk);
            #1;
            // Check that read shows old data (initialized value)
            if (dpo !== ((i + 10) * 3) % 256) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple ops: Read at addr %0d = %0h, expected %0h", 
                       i + 10, dpo, ((i + 10) * 3) % 256);
            end
            we = 0;
        end
        
        // Verify all writes from test 6 took effect
        for (integer i = 0; i < 4; i = i + 1) begin
            check_read(i + 10, 8'h10 + i, "Multiple ops verification");
        end
        
        // Test 7: Boundary addresses
        test_num = 7;
        $display("Test %0d: Boundary addresses", test_num);
        // Test address 0 and DEPTH-1
        write_mem(0, 8'h01);
        write_mem(DEPTH-1, 8'hFE);
        check_read(0, 8'h01, "Boundary addr 0");
        check_read(DEPTH-1, 8'hFE, "Boundary addr max");
        
        // Test 8: Read during write to same address (write-first behavior)
        test_num = 8;
        $display("Test %0d: Read during write to same address", test_num);
        @(negedge clk);
        we = 1;
        a = 2;
        di = 8'h22;
        dpra = 2; // Same address as write
        @(posedge clk);
        #1;
        // Since read is asynchronous, it should show old data during write
        if (dpo !== 8'h06) begin // (2*3)%256 = 6
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write same addr: Read at addr 2 = %0h, expected 06", dpo);
        end
        we = 0;
        // After write completes, read should show new data
        check_read(2, 8'h22, "Read after write same addr");
        
        // Test 9: Verify all memory contents are correct
        test_num = 9;
        $display("Test %0d: Full memory verification", test_num);
        // Check all addresses that were modified
        check_read(0, 8'h01, "Final check addr 0");
        check_read(2, 8'h22, "Final check addr 2");
        check_read(3, 8'h3C, "Final check addr 3");
        check_read(5, 8'hA5, "Final check addr 5");
        check_read(7, 8'h77, "Final check addr 7");
        check_read(10, 8'h10, "Final check addr 10");
        check_read(11, 8'h11, "Final check addr 11");
        check_read(12, 8'h12, "Final check addr 12");
        check_read(13, 8'h13, "Final check addr 13");
        check_read(DEPTH-1, 8'hFE, "Final check addr max");
        
        // Test 10: Verify unmodified addresses still have initial values
        test_num = 10;
        $display("Test %0d: Unmodified addresses verification", test_num);
        check_read(1, 8'h03, "Unmodified addr 1");
        check_read(4, 8'h0C, "Unmodified addr 4");
        check_read(6, 8'h12, "Unmodified addr 6");
        check_read(8, 8'h18, "Unmodified addr 8");
        check_read(9, 8'h1B, "Unmodified addr 9");
        check_read(14, 8'h2A, "Unmodified addr 14");
        check_read(15, 8'h2D, "Unmodified addr 15");
        
        // All tests passed
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Testbench timeout");
    end

endmodule
