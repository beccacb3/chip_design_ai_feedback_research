`timescale 1ns/1ps

module tb_REQ_WB_WRITE_DETECTION;
    parameter BW = 32;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 1;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count = 0;
    reg [BW-1:0] read_val;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(1)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task to perform reset
    task do_reset;
        begin
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task to perform a write operation
    task do_write;
        input [BW-1:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write acknowledge not asserted for valid write");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task to perform a read operation
    task do_read;
        output [BW-1:0] read_data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read acknowledge not asserted for valid read");
            end
            read_data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task to check write detection - write should be accepted
    task check_wb_write_asserted;
        input [BW-1:0] test_data;
        reg [BW-1:0] read_back;
        begin
            // Perform write with all control signals asserted
            do_write(test_data);
            
            // Read back to verify write was accepted
            do_read(read_back);
            
            // Check if write was detected (value should be loaded)
            if (read_back !== test_data) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with cyc/stb/we asserted was not detected. Expected 0x%0h, got 0x%0h", test_data, read_back);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check write deassertion - write should be ignored
    task check_wb_write_deasserted;
        input [BW-1:0] test_data;
        reg [BW-1:0] read_back;
        reg [BW-1:0] expected_value;
        begin
            // First, set a known value
            do_write(32'hA5A5A5A5);
            
            // Attempt write with cyc=0
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = test_data;
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write acknowledge asserted for invalid write (cyc=0)");
            end
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
            
            // Read back - should still be old value
            do_read(read_back);
            expected_value = 32'hA5A5A5A5;
            if (read_back !== expected_value) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with cyc=0 was incorrectly detected. Expected 0x%0h, got 0x%0h", expected_value, read_back);
            end
            
            // Attempt write with stb=0
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = test_data;
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write acknowledge asserted for invalid write (stb=0)");
            end
            i_wb_cyc = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
            
            // Read back - should still be old value
            do_read(read_back);
            if (read_back !== expected_value) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with stb=0 was incorrectly detected. Expected 0x%0h, got 0x%0h", expected_value, read_back);
            end
            
            // Attempt write with we=0 (this is a read, should be acknowledged)
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = test_data;
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read acknowledge not asserted for valid read (we=0)");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_data = 0;
            @(negedge i_clk);
            
            // Read back - should still be old value (read doesn't modify)
            do_read(read_back);
            if (read_back !== expected_value) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read with we=0 incorrectly modified value. Expected 0x%0h, got 0x%0h", expected_value, read_back);
            end
            
            // Attempt write with all signals deasserted
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = test_data;
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write acknowledge asserted for invalid write (all signals deasserted)");
            end
            i_wb_data = 0;
            @(negedge i_clk);
            
            // Read back - should still be old value
            do_read(read_back);
            if (read_back !== expected_value) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with all signals deasserted was incorrectly detected. Expected 0x%0h, got 0x%0h", expected_value, read_back);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        do_reset();
        
        // Test 1: Write detection with all signals asserted
        check_wb_write_asserted(32'h12345678);
        
        // Test 2: Write detection with different value
        check_wb_write_asserted(32'hDEADBEEF);
        
        // Test 3: Write detection with zero value
        check_wb_write_asserted(32'h00000000);
        
        // Test 4: Write detection with max value
        check_wb_write_asserted(32'hFFFFFFFF);
        
        // Test 5: Write deassertion - cyc=0
        check_wb_write_deasserted(32'hCAFEBABE);
        
        // Test 6: Write deassertion - stb=0
        check_wb_write_deasserted(32'h0F0F0F0F);
        
        // Test 7: Write deassertion - we=0 (read operation)
        check_wb_write_deasserted(32'hF0F0F0F0);
        
        // Test 8: Write deassertion - all signals low
        check_wb_write_deasserted(32'h55555555);
        
        // Test 9: Verify ack behavior for write
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'hAABBCCDD;
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write acknowledge not asserted for valid write");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
        
        // Test 10: Verify no ack for invalid write (cyc=0)
        begin
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h11223344;
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write acknowledge asserted for invalid write (cyc=0)");
            end
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
        
        // Test 11: Verify no ack for invalid write (stb=0)
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = 32'h55667788;
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write acknowledge asserted for invalid write (stb=0)");
            end
            i_wb_cyc = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
        
        // Test 12: Verify ack for read (we=0) - valid bus operation
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 32'h99AABBCC;
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read acknowledge not asserted for valid read (we=0)");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
        
        // Test 13: Verify stall is always 0
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Stall signal should always be 0");
        end
        
        // Test 14: Verify write detection with timer running
        begin
            // Start timer
            do_write(32'h00000010); // Set value and start (bit 31 = 0 for no reload)
            i_ce = 1;
            @(negedge i_clk);
            @(negedge i_clk);
            
            // Write new value while running
            do_write(32'h00000020);
            
            // Read back to verify new value was loaded
            do_read(read_val);
            if (read_val !== 32'h00000020) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write while running not detected. Expected 0x20, got 0x%0h", read_val);
            end
            i_ce = 0;
        end
        
        // Test 15: Verify write detection with reload enable
        begin
            // Write with reload enable (bit 31 = 1)
            do_write(32'h80000010);
            
            // Read back to verify reload value was stored
            do_read(read_val);
            if (read_val !== 32'h80000010) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with reload enable not detected. Expected 0x80000010, got 0x%0h", read_val);
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Testbench timeout");
    end

endmodule
