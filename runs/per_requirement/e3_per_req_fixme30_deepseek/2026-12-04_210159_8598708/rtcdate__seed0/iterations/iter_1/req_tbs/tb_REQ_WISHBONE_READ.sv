`timescale 1ns/1ps

module tb_REQ_WISHBONE_READ;
    // DUT signals
    reg i_clk = 0;
    reg i_ppd = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [31:0] i_wb_data = 32'h0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;
    
    // DUT instantiation
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Test variables
    integer test_count = 0;
    reg [31:0] expected_data;
    
    // Task to perform Wishbone read
    task wb_read;
        input [31:0] expected;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            // Check ack asserted
            if (o_wb_ack !== 1'b1)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack not asserted during read");
            // Check data
            if (o_wb_data !== expected)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch. Expected %h, got %h", expected, o_wb_data);
            // Check stall deasserted
            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall should be deasserted");
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Task to perform Wishbone write
    task wb_write;
        input [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 1'b1)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack not asserted during write");
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
        end
    endtask
    
    // Task to check stall signal
    task check_no_stall;
        begin
            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal should always be 0");
        end
    endtask
    
    // Initial test sequence
    initial begin
        // Wait for initialization
        #20;
        
        // Test 1: Write known date and read back
        // Format: {2'h0, year, 3'h0, month, 2'h0, day}
        // Write year=2024, month=1, day=1
        wb_write(32'h07E8_0101); // 2024-01-01
        expected_data = 32'h07E8_0101;
        wb_read(expected_data);
        
        // Test 2: Write year=2024, month=2, day=29 (leap year test)
        wb_write(32'h07E8_021D); // 2024-02-29
        expected_data = 32'h07E8_021D;
        wb_read(expected_data);
        
        // Test 3: Write different date and verify read
        // Write year=2023, month=12, day=31
        wb_write(32'h07E7_0C1F); // 2023-12-31
        expected_data = 32'h07E7_0C1F;
        wb_read(expected_data);
        
        // Test 4: Write year=2000, month=1, day=1 (century leap year)
        wb_write(32'h07D0_0101); // 2000-01-01
        expected_data = 32'h07D0_0101;
        wb_read(expected_data);
        
        // Test 5: Write year=1900, month=2, day=28 (non-leap century)
        wb_write(32'h076C_021C); // 1900-02-28
        expected_data = 32'h076C_021C;
        wb_read(expected_data);
        
        // Test 6: Write year=2100, month=6, day=15
        wb_write(32'h0834_060F); // 2100-06-15
        expected_data = 32'h0834_060F;
        wb_read(expected_data);
        
        // Test 7: Verify stall is always deasserted
        check_no_stall;
        
        // Test 8: Read after increment (ppd pulse)
        // Write year=2024, month=2, day=28
        wb_write(32'h07E8_021C); // 2024-02-28
        // Pulse ppd to increment to Feb 29 (leap year)
        @(negedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        #1;
        i_ppd = 0;
        @(negedge i_clk);
        // Read should show Feb 29
        expected_data = 32'h07E8_021D; // 2024-02-29
        wb_read(expected_data);
        
        // Test 9: Read after month rollover
        // Write year=2024, month=2, day=29
        wb_write(32'h07E8_021D); // 2024-02-29
        // Pulse ppd to increment to Mar 1
        @(negedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        #1;
        i_ppd = 0;
        @(negedge i_clk);
        // Read should show Mar 1
        expected_data = 32'h07E8_0301; // 2024-03-01
        wb_read(expected_data);
        
        // Test 10: Read with no bus cycle (ack should be 0)
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0)
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack should be 0 when no bus cycle");
        
        // Test 11: Read with cyc but no stb
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0)
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack should be 0 when stb is 0");
        @(negedge i_clk);
        i_wb_cyc = 0;
        
        // Test 12: Verify data format for various dates
        // Write year=2024, month=12, day=31
        wb_write(32'h07E8_0C1F); // 2024-12-31
        expected_data = 32'h07E8_0C1F;
        wb_read(expected_data);
        
        // Test 13: Write year=2025, month=1, day=1
        wb_write(32'h07E9_0101); // 2025-01-01
        expected_data = 32'h07E9_0101;
        wb_read(expected_data);
        
        // Test 14: Verify stall remains 0 during active read
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_stall !== 1'b0)
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall should be 0 during active read");
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        
        // Test 15: Verify ack timing (asserted on same cycle as valid transaction)
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b1)
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack should be asserted on valid read cycle");
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        
        // Summary
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end
    
    // Monitor for unexpected failures
    always @(posedge i_clk) begin
        if (o_wb_stall !== 1'b0)
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal violated");
    end

endmodule
