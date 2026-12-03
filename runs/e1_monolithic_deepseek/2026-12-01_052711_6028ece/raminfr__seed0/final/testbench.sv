`timescale 1ns/1ps

module tb_raminfr;
    // Parameters
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    // Signals
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // Expected memory model
    logic [data_width-1:0] expected_mem [depth];
    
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
    task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        begin
            @(negedge clk);
            we = 1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            expected_mem[addr] = data;
            we = 0;
        end
    endtask
    
    // Task to check read data
    task check_read(input [addr_width-1:0] addr, input [data_width-1:0] expected_data, input string test_name);
        begin
            dpra = addr;
            #1;
            if (dpo !== expected_data) begin
                $display("FAIL: %s - Address %0d: Expected %0d, Got %0d", 
                         test_name, addr, expected_data, dpo);
                $fatal(1, "FAIL: %s", test_name);
            end
        end
    endtask
    
    // Task to initialize memory
    task init_memory();
        begin
            for (int i = 0; i < depth; i++) begin
                expected_mem[i] = 0;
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
        
        // Initialize expected memory
        init_memory();
        
        // Wait for reset/initialization
        @(negedge clk);
        #1;
        
        // Test 1: Write and read different addresses
        $display("Test 1: Basic write/read operations");
        write_data(4'h0, 8'hAA);
        write_data(4'h1, 8'h55);
        write_data(4'h2, 8'hFF);
        write_data(4'h3, 8'h00);
        
        check_read(4'h0, 8'hAA, "Test 1 - Address 0");
        check_read(4'h1, 8'h55, "Test 1 - Address 1");
        check_read(4'h2, 8'hFF, "Test 1 - Address 2");
        check_read(4'h3, 8'h00, "Test 1 - Address 3");
        
        // Test 2: Simultaneous read and write at different addresses
        $display("Test 2: Simultaneous read/write at different addresses");
        @(negedge clk);
        we = 1;
        a = 4'h4;
        di = 8'h12;
        dpra = 4'h0;  // Read from previously written address
        @(posedge clk);
        #1;
        expected_mem[4'h4] = 8'h12;
        if (dpo !== 8'hAA) begin
            $display("FAIL: Test 2 - Expected %0d, Got %0d", 8'hAA, dpo);
            $fatal(1, "FAIL: Test 2 - Simultaneous read/write");
        end
        we = 0;
        
        // Test 3: Write to same address as read
        $display("Test 3: Write and read same address");
        @(negedge clk);
        we = 1;
        a = 4'h5;
        di = 8'h34;
        dpra = 4'h5;  // Read from write address
        @(posedge clk);
        #1;
        expected_mem[4'h5] = 8'h34;
        // After write, dpo should reflect the new value (combinational read)
        if (dpo !== 8'h34) begin
            $display("FAIL: Test 3 - Expected new value %0d, Got %0d", 8'h34, dpo);
            $fatal(1, "FAIL: Test 3 - Write/read same address");
        end
        we = 0;
        
        // Test 4: Verify write to same address as read after write
        check_read(4'h5, 8'h34, "Test 4 - Verify write to read address");
        
        // Test 5: Write all addresses and verify
        $display("Test 5: Write all addresses");
        for (int i = 0; i < depth; i++) begin
            write_data(i[addr_width-1:0], i[data_width-1:0]);
        end
        
        // Verify all addresses
        for (int i = 0; i < depth; i++) begin
            check_read(i[addr_width-1:0], i[data_width-1:0], "Test 5 - Verify all addresses");
        end
        
        // Test 6: Overwrite existing data
        $display("Test 6: Overwrite existing data");
        write_data(4'h0, 8'h11);
        write_data(4'h1, 8'h22);
        write_data(4'h2, 8'h33);
        
        check_read(4'h0, 8'h11, "Test 6 - Overwrite address 0");
        check_read(4'h1, 8'h22, "Test 6 - Overwrite address 1");
        check_read(4'h2, 8'h33, "Test 6 - Overwrite address 2");
        
        // Test 7: Write enable low - no write operation
        $display("Test 7: Write enable low");
        // First write a known value to address 6
        write_data(4'h6, 8'h00);
        check_read(4'h6, 8'h00, "Test 7 - Pre-write check");
        
        // Now attempt write with we=0
        @(negedge clk);
        we = 0;
        a = 4'h6;
        di = 8'h99;
        dpra = 4'h6;
        @(posedge clk);
        #1;
        // Memory should not be written, so dpo should still be 0
        if (dpo !== 8'h00) begin
            $display("FAIL: Test 7 - Expected %0d, Got %0d", 8'h00, dpo);
            $fatal(1, "FAIL: Test 7 - Write enable low");
        end
        
        // Test 8: Boundary addresses
        $display("Test 8: Boundary addresses");
        write_data(4'hF, 8'hAB);
        write_data(4'h0, 8'hCD);
        
        check_read(4'hF, 8'hAB, "Test 8 - Max address");
        check_read(4'h0, 8'hCD, "Test 8 - Min address");
        
        // Test 9: Random data patterns
        $display("Test 9: Random data patterns");
        for (int i = 0; i < 10; i++) begin
            logic [addr_width-1:0] addr;
            logic [data_width-1:0] data;
            addr = $urandom % depth;
            data = $urandom;
            write_data(addr, data);
            check_read(addr, data, "Test 9 - Random pattern");
        end
        
        // Test 10: Continuous read operation
        $display("Test 10: Continuous read operation");
        write_data(4'h7, 8'h77);
        write_data(4'h8, 8'h88);
        write_data(4'h9, 8'h99);
        
        // Read multiple addresses in sequence
        dpra = 4'h7;
        #1;
        if (dpo !== 8'h77) begin
            $fatal(1, "FAIL: Test 10 - Read address 7");
        end
        
        dpra = 4'h8;
        #1;
        if (dpo !== 8'h88) begin
            $fatal(1, "FAIL: Test 10 - Read address 8");
        end
        
        dpra = 4'h9;
        #1;
        if (dpo !== 8'h99) begin
            $fatal(1, "FAIL: Test 10 - Read address 9");
        end
        
        // Test 11: Write with different data widths
        $display("Test 11: Data width boundary values");
        write_data(4'hA, 8'h00);
        write_data(4'hB, 8'hFF);
        write_data(4'hC, 8'h80);
        write_data(4'hD, 8'h7F);
        
        check_read(4'hA, 8'h00, "Test 11 - Min value");
        check_read(4'hB, 8'hFF, "Test 11 - Max value");
        check_read(4'hC, 8'h80, "Test 11 - MSB set");
        check_read(4'hD, 8'h7F, "Test 11 - MSB clear");
        
        // Test 12: Verify data integrity after multiple operations
        $display("Test 12: Data integrity after multiple operations");
        // Write a known pattern
        for (int i = 0; i < depth; i++) begin
            write_data(i[addr_width-1:0], (i[data_width-1:0] ^ 8'hA5));
        end
        
        // Verify all data
        for (int i = 0; i < depth; i++) begin
            check_read(i[addr_width-1:0], (i[data_width-1:0] ^ 8'hA5), "Test 12 - Data integrity");
        end
        
        // Test 13: Back-to-back writes
        $display("Test 13: Back-to-back writes");
        @(negedge clk);
        we = 1;
        a = 4'h0;
        di = 8'h01;
        @(posedge clk);
        #1;
        expected_mem[4'h0] = 8'h01;
        
        @(negedge clk);
        a = 4'h1;
        di = 8'h02;
        @(posedge clk);
        #1;
        expected_mem[4'h1] = 8'h02;
        
        @(negedge clk);
        a = 4'h2;
        di = 8'h03;
        @(posedge clk);
        #1;
        expected_mem[4'h2] = 8'h03;
        we = 0;
        
        check_read(4'h0, 8'h01, "Test 13 - Back-to-back write 0");
        check_read(4'h1, 8'h02, "Test 13 - Back-to-back write 1");
        check_read(4'h2, 8'h03, "Test 13 - Back-to-back write 2");
        
        // Test 14: Read during write to different address
        $display("Test 14: Read during write to different address");
        @(negedge clk);
        we = 1;
        a = 4'hE;
        di = 8'h5A;
        dpra = 4'h0;  // Read from address 0
        @(posedge clk);
        #1;
        expected_mem[4'hE] = 8'h5A;
        if (dpo !== 8'h01) begin
            $display("FAIL: Test 14 - Expected %0d, Got %0d", 8'h01, dpo);
            $fatal(1, "FAIL: Test 14 - Read during write");
        end
        we = 0;
        
        // Test 15: Verify final state
        $display("Test 15: Final state verification");
        check_read(4'hE, 8'h5A, "Test 15 - Final state address E");
        check_read(4'h0, 8'h01, "Test 15 - Final state address 0");
        check_read(4'h1, 8'h02, "Test 15 - Final state address 1");
        check_read(4'h2, 8'h03, "Test 15 - Final state address 2");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $display("FAIL: Testbench timeout");
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
