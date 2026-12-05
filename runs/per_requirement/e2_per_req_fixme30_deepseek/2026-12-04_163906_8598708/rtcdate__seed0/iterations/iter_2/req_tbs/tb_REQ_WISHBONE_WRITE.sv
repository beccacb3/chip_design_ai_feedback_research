`timescale 1ns/1ps

module tb_REQ_WISHBONE_WRITE;
    // DUT signals
    reg i_clk = 0;
    reg i_ppd = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [31:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;
    
    // Expected values
    reg [5:0] exp_day;
    reg [4:0] exp_mon;
    reg [13:0] exp_year;
    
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
    
    // Task to perform Wishbone write with ack verification
    task wb_write(input [31:0] data);
        begin
            // Wait for negedge to set signals
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for posedge (DUT samples) then negedge
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack is asserted
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] ack not asserted during write");
            end
            
            // Deassert signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for negedge to settle
            @(negedge i_clk);
        end
    endtask
    
    // Task to check current date
    task check_date(input string test_name);
        begin
            // Wait for negedge to sample stable output
            @(negedge i_clk);
            if (o_wb_data[5:0] !== exp_day) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] %s - Day mismatch: expected %0d, got %0d", 
                       test_name, exp_day, o_wb_data[5:0]);
            end
            if (o_wb_data[12:8] !== exp_mon) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] %s - Month mismatch: expected %0d, got %0d", 
                       test_name, exp_mon, o_wb_data[12:8]);
            end
            if (o_wb_data[29:16] !== exp_year) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] %s - Year mismatch: expected %0d, got %0d", 
                       test_name, exp_year, o_wb_data[29:16]);
            end
        end
    endtask
    
    // Task to initialize date to known state
    task init_date(input [5:0] day, input [4:0] mon, input [13:0] year);
        reg [31:0] write_data;
        begin
            exp_day = day;
            exp_mon = mon;
            exp_year = year;
            // Correct bit field construction:
            // day in bits [5:0], month in bits [12:8], year in bits [29:16]
            write_data = (year << 16) | (mon << 8) | day;
            wb_write(write_data);
            check_date("init_date");
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for reset/initialization
        #20;
        
        // Test 1: write_day - Update only day
        init_date(15, 6, 2024);
        wb_write(32'h0020_0010); // day=16, month=0xFF (disabled), year=0xFF (disabled)
        exp_day = 16;
        check_date("write_day");
        
        // Test 2: write_month - Update only month
        init_date(15, 6, 2024);
        wb_write(32'h0020_FF07); // day=0xFF (disabled), month=7, year=0xFF (disabled)
        exp_mon = 7;
        check_date("write_month");
        
        // Test 3: write_year - Update only year
        init_date(15, 6, 2024);
        wb_write(32'h07E5_FF0F); // day=0xFF (disabled), month=0xFF (disabled), year=2025
        exp_year = 2025;
        check_date("write_year");
        
        // Test 4: write_day_disabled - Day byte is 0xFF, should not update
        init_date(15, 6, 2024);
        wb_write(32'h07E8_FF06); // day=0xFF (disabled), month=6, year=2024
        check_date("write_day_disabled");
        
        // Test 5: write_month_disabled - Month byte is 0xFF, should not update
        init_date(15, 6, 2024);
        wb_write(32'h07E8_FF0F); // day=15, month=0xFF (disabled), year=2024
        check_date("write_month_disabled");
        
        // Test 6: write_year_disabled - Year bytes are 0xFF, should not update
        init_date(15, 6, 2024);
        wb_write(32'hFFFF_FF0F); // day=15, month=6, year=0xFFFF (disabled)
        check_date("write_year_disabled");
        
        // Test 7: write_all_disabled - All bytes are 0xFF, nothing should change
        init_date(15, 6, 2024);
        wb_write(32'hFFFF_FFFF); // All disabled
        check_date("write_all_disabled");
        
        // Test 8: Write all fields simultaneously
        init_date(15, 6, 2024);
        wb_write(32'h07E9_0710); // day=16, month=7, year=2025
        exp_day = 16;
        exp_mon = 7;
        exp_year = 2025;
        check_date("write_all_fields");
        
        // Test 9: Boundary values - day max (31), month max (12), year max
        init_date(1, 1, 2000);
        wb_write(32'h7FFF_0C1F); // day=31, month=12, year=32767
        exp_day = 31;
        exp_mon = 12;
        exp_year = 32767;
        check_date("write_boundary_max");
        
        // Test 10: Boundary values - day min (1), month min (1), year min (0)
        init_date(15, 6, 2024);
        wb_write(32'h0000_0101); // day=1, month=1, year=0
        exp_day = 1;
        exp_mon = 1;
        exp_year = 0;
        check_date("write_boundary_min");
        
        // Test 11: Verify ack and stall behavior
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h07E8_060F; // day=15, month=6, year=2024
        @(posedge i_clk);
        @(negedge i_clk);
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] ack not asserted during write");
        end
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] stall should always be 0");
        end
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(negedge i_clk);
        
        // Test 12: Write with only cyc and stb, no we (read operation)
        init_date(15, 6, 2024);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        i_wb_data = 32'h07E8_0610; // Should not write
        @(posedge i_clk);
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(negedge i_clk);
        check_date("write_without_we");
        
        // Test 13: Write with cyc=0, stb=1 (invalid cycle)
        init_date(15, 6, 2024);
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h07E8_0610; // Should not write
        @(posedge i_clk);
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(negedge i_clk);
        check_date("write_without_cyc");
        
        // Test 14: Write with cyc=1, stb=0 (invalid strobe)
        init_date(15, 6, 2024);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 0;
        i_wb_we = 1;
        i_wb_data = 32'h07E8_0610; // Should not write
        @(posedge i_clk);
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(negedge i_clk);
        check_date("write_without_stb");
        
        // Test 15: Consecutive writes
        init_date(1, 1, 2000);
        wb_write(32'h07E8_060F); // day=15, month=6, year=2024
        exp_day = 15;
        exp_mon = 6;
        exp_year = 2024;
        check_date("write_1");
        
        wb_write(32'h07E9_0710); // day=16, month=7, year=2025
        exp_day = 16;
        exp_mon = 7;
        exp_year = 2025;
        check_date("write_2");
        
        wb_write(32'h07EA_0811); // day=17, month=8, year=2026
        exp_day = 17;
        exp_mon = 8;
        exp_year = 2026;
        check_date("write_3");
        
        // Test 16: Write with ppd simultaneously
        init_date(15, 6, 2024);
        @(negedge i_clk);
        i_ppd = 1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h07E8_0610; // day=16, month=6, year=2024
        @(posedge i_clk);
        @(negedge i_clk);
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(negedge i_clk);
        exp_day = 16;
        check_date("write_with_ppd");
        
        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Simulation timeout");
    end

endmodule
