`timescale 1ns/1ps

module tb_REQ_MONTH_INCREMENT;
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
    
    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;
    
    // Task: Write date via Wishbone
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task: Read date via Wishbone
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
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
    
    // Task: Check month value
    task check_month(input [4:0] expected, input string scenario);
        reg [31:0] read_data;
        reg [4:0] actual_month;
        begin
            wb_read(read_data);
            actual_month = read_data[12:8]; // month is bits [12:8]
            if (actual_month !== expected) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Expected month %0d, got %0d", 
                       scenario, expected, actual_month);
            end
        end
    endtask
    
    // Task: Check full date
    task check_date(input [4:0] exp_mon, input [4:0] exp_day, input [15:0] exp_year, 
                    input string scenario);
        reg [31:0] read_data;
        reg [4:0] actual_mon;
        reg [4:0] actual_day;
        reg [15:0] actual_year;
        begin
            wb_read(read_data);
            actual_mon = read_data[12:8];
            actual_day = read_data[4:0];
            actual_year = read_data[31:16];
            if (actual_mon !== exp_mon || actual_day !== exp_day || actual_year !== exp_year) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Expected mon=%0d day=%0d year=%0d, got mon=%0d day=%0d year=%0d",
                       scenario, exp_mon, exp_day, exp_year, actual_mon, actual_day, actual_year);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        reg [31:0] read_data;
        
        // Wait for reset/initialization
        #20;
        
        // ========== Test 1: month_increment ==========
        // Set date to Jan 31, 2020 (non-leap year)
        wb_write(32'h2020_0131); // year=2020, month=01, day=31
        check_date(5'd1, 5'd31, 16'd2020, "month_increment setup");
        
        // Apply PPD - should go to Feb 1
        apply_ppd();
        check_date(5'd2, 5'd1, 16'd2020, "month_increment Jan31->Feb1");
        
        // Test Feb 28, 2021 (non-leap year) -> Mar 1
        wb_write(32'h2021_0228);
        check_date(5'd2, 5'd28, 16'd2021, "month_increment setup Feb28");
        apply_ppd();
        check_date(5'd3, 5'd1, 16'd2021, "month_increment Feb28->Mar1");
        
        // Test Apr 30 -> May 1
        wb_write(32'h2021_0430);
        check_date(5'd4, 5'd30, 16'd2021, "month_increment setup Apr30");
        apply_ppd();
        check_date(5'd5, 5'd1, 16'd2021, "month_increment Apr30->May1");
        
        // Test Jun 30 -> Jul 1
        wb_write(32'h2021_0630);
        check_date(5'd6, 5'd30, 16'd2021, "month_increment setup Jun30");
        apply_ppd();
        check_date(5'd7, 5'd1, 16'd2021, "month_increment Jun30->Jul1");
        
        // Test Sep 30 -> Oct 1
        wb_write(32'h2021_0930);
        check_date(5'd9, 5'd30, 16'd2021, "month_increment setup Sep30");
        apply_ppd();
        check_date(5'd10, 5'd1, 16'd2021, "month_increment Sep30->Oct1");
        
        // Test Nov 30 -> Dec 1
        wb_write(32'h2021_1130);
        check_date(5'd11, 5'd30, 16'd2021, "month_increment setup Nov30");
        apply_ppd();
        check_date(5'd12, 5'd1, 16'd2021, "month_increment Nov30->Dec1");
        
        // ========== Test 2: month_tens_increment ==========
        // Test Sep 30 -> Oct 1 (tens digit changes from 0 to 1)
        wb_write(32'h2021_0930);
        check_date(5'd9, 5'd30, 16'd2021, "month_tens_increment setup Sep30");
        apply_ppd();
        check_date(5'd10, 5'd1, 16'd2021, "month_tens_increment Sep30->Oct1");
        
        // Test Dec 31 -> Jan 1 (tens digit wraps from 1 to 0)
        wb_write(32'h2021_1231);
        check_date(5'd12, 5'd31, 16'd2021, "month_tens_increment setup Dec31");
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2022, "month_tens_increment Dec31->Jan1");
        
        // ========== Test 3: year_end_reset ==========
        // Test Dec 31, 2021 -> Jan 1, 2022
        wb_write(32'h2021_1231);
        check_date(5'd12, 5'd31, 16'd2021, "year_end_reset setup");
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2022, "year_end_reset Dec31->Jan1");
        
        // Test Dec 31, 2023 -> Jan 1, 2024
        wb_write(32'h2023_1231);
        check_date(5'd12, 5'd31, 16'd2023, "year_end_reset setup 2023");
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2024, "year_end_reset Dec31 2023->Jan1 2024");
        
        // Test Dec 31, 2099 -> Jan 1, 2100
        wb_write(32'h2099_1231);
        check_date(5'd12, 5'd31, 16'd2099, "year_end_reset setup 2099");
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2100, "year_end_reset Dec31 2099->Jan1 2100");
        
        // ========== Additional edge cases ==========
        // Test Feb 29, 2020 (leap year) -> Mar 1
        wb_write(32'h2020_0229);
        check_date(5'd2, 5'd29, 16'd2020, "leap year Feb29 setup");
        apply_ppd();
        check_date(5'd3, 5'd1, 16'd2020, "leap year Feb29->Mar1");
        
        // Test Feb 28, 2020 (leap year) -> Feb 29 (not month increment)
        wb_write(32'h2020_0228);
        check_date(5'd2, 5'd28, 16'd2020, "leap year Feb28 setup");
        apply_ppd();
        check_date(5'd2, 5'd29, 16'd2020, "leap year Feb28->Feb29");
        
        // Test month increment from 10 to 11
        wb_write(32'h2021_1031);
        check_date(5'd10, 5'd31, 16'd2021, "Oct31 setup");
        apply_ppd();
        check_date(5'd11, 5'd1, 16'd2021, "Oct31->Nov1");
        
        // Test month increment from 11 to 12
        wb_write(32'h2021_1130);
        check_date(5'd11, 5'd30, 16'd2021, "Nov30 setup");
        apply_ppd();
        check_date(5'd12, 5'd1, 16'd2021, "Nov30->Dec1");
        
        // Test month increment from 12 to 1 (year end)
        wb_write(32'h2021_1231);
        check_date(5'd12, 5'd31, 16'd2021, "Dec31 setup");
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2022, "Dec31->Jan1");
        
        // Test multiple consecutive PPD pulses
        wb_write(32'h2021_0131);
        check_date(5'd1, 5'd31, 16'd2021, "multi PPD setup");
        apply_ppd(); // -> Feb 1
        check_date(5'd2, 5'd1, 16'd2021, "multi PPD 1");
        apply_ppd(); // -> Feb 2
        check_date(5'd2, 5'd2, 16'd2021, "multi PPD 2");
        apply_ppd(); // -> Feb 3
        check_date(5'd2, 5'd3, 16'd2021, "multi PPD 3");
        
        // Test month increment with day 31 in months with 31 days
        wb_write(32'h2021_0331);
        check_date(5'd3, 5'd31, 16'd2021, "Mar31 setup");
        apply_ppd();
        check_date(5'd4, 5'd1, 16'd2021, "Mar31->Apr1");
        
        wb_write(32'h2021_0531);
        check_date(5'd5, 5'd31, 16'd2021, "May31 setup");
        apply_ppd();
        check_date(5'd6, 5'd1, 16'd2021, "May31->Jun1");
        
        wb_write(32'h2021_0731);
        check_date(5'd7, 5'd31, 16'd2021, "Jul31 setup");
        apply_ppd();
        check_date(5'd8, 5'd1, 16'd2021, "Jul31->Aug1");
        
        wb_write(32'h2021_0831);
        check_date(5'd8, 5'd31, 16'd2021, "Aug31 setup");
        apply_ppd();
        check_date(5'd9, 5'd1, 16'd2021, "Aug31->Sep1");
        
        // Test century year (2100 is not leap year)
        wb_write(32'h2100_0228);
        check_date(5'd2, 5'd28, 16'd2100, "century non-leap Feb28 setup");
        apply_ppd();
        check_date(5'd3, 5'd1, 16'd2100, "century non-leap Feb28->Mar1");
        
        // Test 400-year leap (2000 is leap year)
        wb_write(32'h2000_0229);
        check_date(5'd2, 5'd29, 16'd2000, "400-year leap Feb29 setup");
        apply_ppd();
        check_date(5'd3, 5'd1, 16'd2000, "400-year leap Feb29->Mar1");
        
        // All tests passed
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

endmodule
