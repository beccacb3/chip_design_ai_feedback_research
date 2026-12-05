`timescale 1ns/1ps

module tb_REQ_DAY_INCREMENT;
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
    
    // Task: Write date via Wishbone
    task write_date(input [7:0] day, input [7:0] mon, input [15:0] year);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {year, mon, day};
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task: Read date and check
    task check_date(input [7:0] exp_day, input [7:0] exp_mon, input [15:0] exp_year, input string test_name);
        reg [31:0] read_data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            if (read_data[7:0] !== exp_day) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Day mismatch. Expected %02h, got %02h", test_name, exp_day, read_data[7:0]);
            end
            if (read_data[15:8] !== exp_mon) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Month mismatch. Expected %02h, got %02h", test_name, exp_mon, read_data[15:8]);
            end
            if (read_data[31:16] !== exp_year) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Year mismatch. Expected %04h, got %04h", test_name, exp_year, read_data[31:16]);
            end
        end
    endtask
    
    // Task: Apply one PPD pulse
    task apply_ppd();
        begin
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for reset
        #20;
        
        // Test 1: normal_day_increment (day 01 -> 02)
        write_date(8'h01, 8'h01, 16'h2024);
        check_date(8'h01, 8'h01, 16'h2024, "initial_setup");
        apply_ppd();
        check_date(8'h02, 8'h01, 16'h2024, "normal_day_increment");
        
        // Test 2: day_tens_increment (day 09 -> 10)
        write_date(8'h09, 8'h01, 16'h2024);
        check_date(8'h09, 8'h01, 16'h2024, "setup_day_09");
        apply_ppd();
        check_date(8'h10, 8'h01, 16'h2024, "day_tens_increment");
        
        // Test 3: day_tens_increment again (day 19 -> 20)
        write_date(8'h19, 8'h01, 16'h2024);
        check_date(8'h19, 8'h01, 16'h2024, "setup_day_19");
        apply_ppd();
        check_date(8'h20, 8'h01, 16'h2024, "day_tens_increment_2");
        
        // Test 4: last_day_reset (Jan 31 -> Feb 01)
        write_date(8'h31, 8'h01, 16'h2024);
        check_date(8'h31, 8'h01, 16'h2024, "setup_jan_31");
        apply_ppd();
        check_date(8'h01, 8'h02, 16'h2024, "last_day_reset_jan");
        
        // Test 5: last_day_reset for 30-day month (Apr 30 -> May 01)
        write_date(8'h30, 8'h04, 16'h2024);
        check_date(8'h30, 8'h04, 16'h2024, "setup_apr_30");
        apply_ppd();
        check_date(8'h01, 8'h05, 16'h2024, "last_day_reset_apr");
        
        // Test 6: last_day_reset for February non-leap (Feb 28 -> Mar 01)
        write_date(8'h28, 8'h02, 16'h2023);
        check_date(8'h28, 8'h02, 16'h2023, "setup_feb_28_nonleap");
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2023, "last_day_reset_feb_nonleap");
        
        // Test 7: last_day_reset for February leap (Feb 29 -> Mar 01)
        write_date(8'h29, 8'h02, 16'h2024);
        check_date(8'h29, 8'h02, 16'h2024, "setup_feb_29_leap");
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2024, "last_day_reset_feb_leap");
        
        // Test 8: last_day_reset for December (Dec 31 -> Jan 01 next year)
        write_date(8'h31, 8'h12, 16'h2024);
        check_date(8'h31, 8'h12, 16'h2024, "setup_dec_31");
        apply_ppd();
        check_date(8'h01, 8'h01, 16'h2025, "last_day_reset_dec");
        
        // Test 9: day_tens_increment with wrap (29 -> 30)
        write_date(8'h29, 8'h01, 16'h2024);
        check_date(8'h29, 8'h01, 16'h2024, "setup_day_29");
        apply_ppd();
        check_date(8'h30, 8'h01, 16'h2024, "day_tens_increment_3");
        
        // Test 10: consecutive increments
        write_date(8'h28, 8'h02, 16'h2024);
        check_date(8'h28, 8'h02, 16'h2024, "setup_feb_28_leap");
        apply_ppd();
        check_date(8'h29, 8'h02, 16'h2024, "consecutive_inc_1");
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2024, "consecutive_inc_2");
        
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Testbench timeout");
    end

endmodule
