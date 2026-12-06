`timescale 1ns/1ps

module tb_REQ_WISHBONE_WRITE;
    // DUT signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
    reg [31:0] i_wb_data;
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
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // Task to perform Wishbone write
    task wb_write(input [31:0] data);
        begin
            // Drive signals on negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Hold for one full clock cycle (posedge samples, then negedge)
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Deassert signals on next negedge
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for DUT to settle
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task to check current date
    task check_date(input string test_name);
        begin
            // Sample at negedge after DUT has settled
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
    
    // Task to initialize DUT with known state
    task init_dut();
        begin
            // Reset all signals
            i_ppd = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for a few clock cycles to let DUT settle
            repeat (3) @(negedge i_clk);
            
            // Write initial known date: day=15, month=6, year=2024
            exp_day = 6'd15;
            exp_mon = 5'd6;
            exp_year = 14'd2024;
            
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("init");
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        init_dut();
        
        // Test 1: write_day - Update only day
        $display("Testing write_day...");
        exp_day = 6'd20;
        wb_write({14'd2024, 3'b0, 5'd6, 3'b0, 6'd20});
        check_date("write_day");
        
        // Test 2: write_month - Update only month
        $display("Testing write_month...");
        exp_mon = 5'd9;
        wb_write({14'd2024, 3'b0, 5'd9, 3'b0, 6'd20});
        check_date("write_month");
        
        // Test 3: write_year - Update only year
        $display("Testing write_year...");
        exp_year = 14'd2030;
        wb_write({14'd2030, 3'b0, 5'd9, 3'b0, 6'd20});
        check_date("write_year");
        
        // Test 4: write_day_disabled - Day byte is 0xFF, should not update
        $display("Testing write_day_disabled...");
        wb_write({14'd2030, 3'b0, 5'd9, 3'b0, 6'h3F}); // day = 0x3F (all ones in 6 bits)
        check_date("write_day_disabled");
        
        // Test 5: write_month_disabled - Month byte is 0xFF, should not update
        $display("Testing write_month_disabled...");
        wb_write({14'd2030, 3'b0, 5'h1F, 3'b0, 6'd20}); // month = 0x1F (all ones in 5 bits)
        check_date("write_month_disabled");
        
        // Test 6: write_year_disabled - Year byte is 0xFF, should not update
        $display("Testing write_year_disabled...");
        wb_write({14'h3FFF, 3'b0, 5'd9, 3'b0, 6'd20}); // year = 0x3FFF (all ones in 14 bits)
        check_date("write_year_disabled");
        
        // Test 7: write_all_disabled - All bytes are 0xFF, nothing should update
        $display("Testing write_all_disabled...");
        wb_write({14'h3FFF, 3'b0, 5'h1F, 3'b0, 6'h3F});
        check_date("write_all_disabled");
        
        // Test 8: Verify no update on invalid write (no cyc/stb)
        $display("Testing no write without valid cycle...");
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 1;
        i_wb_data = {14'd1999, 3'b0, 5'd1, 3'b0, 6'd1};
        @(posedge i_clk);
        @(negedge i_clk);
        i_wb_data = 0;
        check_date("no_write_invalid_cycle");
        
        // Test 9: Verify no update on read operation
        $display("Testing no update on read...");
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        i_wb_data = {14'd1999, 3'b0, 5'd1, 3'b0, 6'd1};
        @(posedge i_clk);
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        check_date("no_update_read");
        
        // Test 10: Write with all valid values
        $display("Testing full write...");
        exp_day = 6'd28;
        exp_mon = 5'd12;
        exp_year = 14'd2025;
        wb_write({14'd2025, 3'b0, 5'd12, 3'b0, 6'd28});
        check_date("full_write");
        
        // Test 11: Write with day=0 (boundary)
        $display("Testing day boundary...");
        exp_day = 6'd0;
        wb_write({14'd2025, 3'b0, 5'd12, 3'b0, 6'd0});
        check_date("day_zero");
        
        // Test 12: Write with month=0 (boundary)
        $display("Testing month boundary...");
        exp_mon = 5'd0;
        wb_write({14'd2025, 3'b0, 5'd0, 3'b0, 6'd0});
        check_date("month_zero");
        
        // Test 13: Write with year=0 (boundary)
        $display("Testing year boundary...");
        exp_year = 14'd0;
        wb_write({14'd0, 3'b0, 5'd0, 3'b0, 6'd0});
        check_date("year_zero");
        
        // Test 14: Write with max values
        $display("Testing max values...");
        exp_day = 6'd31;
        exp_mon = 5'd12;
        exp_year = 14'd9999;
        wb_write({14'd9999, 3'b0, 5'd12, 3'b0, 6'd31});
        check_date("max_values");
        
        // Test 15: Sequential writes
        $display("Testing sequential writes...");
        exp_day = 6'd1;
        exp_mon = 5'd1;
        exp_year = 14'd2000;
        wb_write({14'd2000, 3'b0, 5'd1, 3'b0, 6'd1});
        check_date("seq_write_1");
        
        exp_day = 6'd15;
        exp_mon = 5'd6;
        exp_year = 14'd2024;
        wb_write({14'd2024, 3'b0, 5'd6, 3'b0, 6'd15});
        check_date("seq_write_2");
        
        exp_day = 6'd31;
        exp_mon = 5'd12;
        exp_year = 14'd2099;
        wb_write({14'd2099, 3'b0, 5'd12, 3'b0, 6'd31});
        check_date("seq_write_3");
        
        // Test 16: Write with only day update, keep month/year
        $display("Testing day-only update...");
        exp_day = 6'd10;
        wb_write({14'd2099, 3'b0, 5'd12, 3'b0, 6'd10});
        check_date("day_only");
        
        // Test 17: Write with only month update, keep day/year
        $display("Testing month-only update...");
        exp_mon = 5'd3;
        wb_write({14'd2099, 3'b0, 5'd3, 3'b0, 6'd10});
        check_date("month_only");
        
        // Test 18: Write with only year update, keep day/month
        $display("Testing year-only update...");
        exp_year = 14'd2100;
        wb_write({14'd2100, 3'b0, 5'd3, 3'b0, 6'd10});
        check_date("year_only");
        
        // Test 19: Verify ack behavior
        $display("Testing ack behavior...");
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {14'd2100, 3'b0, 5'd3, 3'b0, 6'd10};
        @(posedge i_clk);
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] ack_behavior - Expected ack=1 during write");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Test 20: Verify stall is always 0
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] stall_behavior - Expected stall=0");
        end
        
        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Simulation timeout");
    end

endmodule
