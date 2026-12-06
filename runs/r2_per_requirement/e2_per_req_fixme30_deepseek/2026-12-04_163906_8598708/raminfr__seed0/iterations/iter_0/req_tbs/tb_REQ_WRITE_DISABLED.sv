module tb_REQ_WRITE_DISABLED;
    // DUT interface signals
    logic clk;
    logic we;
    logic [3:0] a;
    logic [3:0] dpra;
    logic [7:0] di;
    logic [7:0] dpo;
    
    // Testbench control
    integer test_count;
    
    // DUT instantiation
    raminfr dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );
    
    // Clock generation task
    task toggle_clk;
        begin
            clk = 0;
            #5;
            clk = 1;
            #5;
            clk = 0;
        end
    endtask
    
    // Write data to memory (helper task)
    task write_mem;
        input [3:0] addr;
        input [7:0] data;
        begin
            we = 1;
            a = addr;
            di = data;
            toggle_clk;
            we = 0;
        end
    endtask
    
    // Read and check memory content
    task check_mem;
        input [3:0] addr;
        input [7:0] expected;
        input string check_name;
        begin
            dpra = addr;
            #1; // Allow combinational read to settle
            if (dpo !== expected) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Address %0d: Expected %0d, Got %0d", 
                       check_name, addr, expected, dpo);
            end
        end
    endtask
    
    // Test scenario: disabled_zero_data
    // Verify no write occurs when we=0 and di=0
    task test_disabled_zero_data;
        begin
            $display("  Testing disabled_zero_data...");
            
            // Initialize memory location 0 with known value
            write_mem(0, 8'hA5);
            check_mem(0, 8'hA5, "Initial write");
            
            // Attempt write with we=0, di=0
            we = 0;
            a = 0;
            di = 8'h00;
            toggle_clk;
            
            // Verify memory unchanged
            check_mem(0, 8'hA5, "Disabled write with zero data");
            
            // Also verify other addresses unaffected
            write_mem(1, 8'h3C);
            we = 0;
            a = 1;
            di = 8'h00;
            toggle_clk;
            check_mem(1, 8'h3C, "Disabled write zero data addr1");
        end
    endtask
    
    // Test scenario: disabled_nonzero_data
    // Verify no write occurs when we=0 and di is non-zero
    task test_disabled_nonzero_data;
        begin
            $display("  Testing disabled_nonzero_data...");
            
            // Initialize memory location 2 with known value
            write_mem(2, 8'h1E);
            check_mem(2, 8'h1E, "Initial write addr2");
            
            // Attempt write with we=0, di non-zero
            we = 0;
            a = 2;
            di = 8'hFF;
            toggle_clk;
            
            // Verify memory unchanged
            check_mem(2, 8'h1E, "Disabled write with non-zero data");
            
            // Test with different non-zero data
            write_mem(3, 8'h55);
            we = 0;
            a = 3;
            di = 8'hAA;
            toggle_clk;
            check_mem(3, 8'h55, "Disabled write non-zero data addr3");
            
            // Test multiple addresses with we=0
            write_mem(4, 8'h12);
            write_mem(5, 8'h34);
            we = 0;
            a = 4;
            di = 8'h56;
            toggle_clk;
            a = 5;
            di = 8'h78;
            toggle_clk;
            check_mem(4, 8'h12, "Disabled write addr4");
            check_mem(5, 8'h34, "Disabled write addr5");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        test_count = 0;
        
        // Wait for initialization
        #10;
        
        $display("Starting REQ_WRITE_DISABLED tests...");
        
        // Run test scenarios
        test_disabled_zero_data();
        test_disabled_nonzero_data();
        
        // Additional edge case: verify we=0 doesn't affect read operation
        $display("  Testing read during disabled write...");
        write_mem(6, 8'h99);
        we = 0;
        a = 6;
        di = 8'h11;
        dpra = 6;
        #1;
        if (dpo !== 8'h99) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read during disabled write - Expected %0d, Got %0d", 8'h99, dpo);
        end
        toggle_clk;
        check_mem(6, 8'h99, "Memory after disabled write with read");
        
        // Verify all previously written data remains intact
        check_mem(0, 8'hA5, "Final check addr0");
        check_mem(1, 8'h3C, "Final check addr1");
        check_mem(2, 8'h1E, "Final check addr2");
        check_mem(3, 8'h55, "Final check addr3");
        check_mem(4, 8'h12, "Final check addr4");
        check_mem(5, 8'h34, "Final check addr5");
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end

endmodule
