module tb_REQ_LEAP_YEAR_CALCULATION;
    // DUT signals
    logic i_clk;
    logic i_ppd;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [31:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [31:0] o_wb_data;
    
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
    
    // Testbench variables
    logic [31:0] read_data;
    int test_num = 0;
    
    // Clock generation
    initial begin
        i_clk = 0;
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h0;
        
        // Run tests
        run_leap_year_tests();
        
        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        $finish;
    end
    
    // Clock toggle task
    task toggle_clk;
        begin
            #5 i_clk = 1;
            #5 i_clk = 0;
        end
    endtask
    
    // Wishbone write task
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            toggle_clk();
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
            toggle_clk();
        end
    endtask
    
    // Wishbone read task
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            toggle_clk();
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            toggle_clk();
        end
    endtask
    
    // Check February rollover behavior for a given year
    task check_february_rollover(input [15:0] yr, input int is_leap);
        int expected_days;
        int day, mon;
        int i;
        logic [31:0] wb_data;
        
        begin
            expected_days = is_leap ? 29 : 28;
            
            // Set to Feb 1
            wb_data = {yr, 8'h02, 8'h01};
            wb_write(wb_data);
            
            // Verify write
            wb_read(read_data);
            if (read_data[31:16] !== yr || read_data[15:8] !== 8'h02 || read_data[7:0] !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Write verification failed for year %0d, got %h", yr, read_data);
            end
            
            // Increment through February
            for (i = 1; i < expected_days; i++) begin
                @(negedge i_clk);
                i_ppd = 1;
                toggle_clk();
                i_ppd = 0;
                toggle_clk();
            end
            
            // Read current date - should be Feb 28/29
            wb_read(read_data);
            day = read_data[7:0];
            mon = read_data[15:8];
            
            if (mon !== 8'h02) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Month changed incorrectly for year %0d, expected Feb, got %0d", yr, mon);
            end
            
            if (day !== expected_days) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Day mismatch for year %0d, expected %0d, got %0d", yr, expected_days, day);
            end
            
            // One more increment should roll to March 1
            @(negedge i_clk);
            i_ppd = 1;
            toggle_clk();
            i_ppd = 0;
            toggle_clk();
            
            wb_read(read_data);
            day = read_data[7:0];
            mon = read_data[15:8];
            
            if (mon !== 8'h03 || day !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Date rollover failed for year %0d, expected Mar 1, got mon=%0d day=%0d", yr, mon, day);
            end
        end
    endtask
    
    // Check leap year behavior for a given year
    task check_leap_year(input [31:0] year, input int expected_leap);
        logic [15:0] yr;
        
        begin
            yr = year[15:0];
            
            // Verify February rollover behavior
            check_february_rollover(yr, expected_leap);
            
            test_num++;
        end
    endtask
    
    // Main test sequence
    task run_leap_year_tests;
        begin
            // Test 1: Non-leap year (2023 - not divisible by 4)
            check_leap_year(32'h000007E7, 0); // 2023
            
            // Test 2: Leap year (2024 - divisible by 4, not century)
            check_leap_year(32'h000007E8, 1); // 2024
            
            // Test 3: Century non-leap year (1900 - divisible by 100, not 400)
            check_leap_year(32'h0000076C, 0); // 1900
            
            // Test 4: Century leap year (2000 - divisible by 400)
            check_leap_year(32'h000007D0, 1); // 2000
            
            // Test 5: Another non-leap year (2100 - century, not divisible by 400)
            check_leap_year(32'h00000834, 0); // 2100
            
            // Test 6: Another leap year (2004 - divisible by 4, not century)
            check_leap_year(32'h000007D4, 1); // 2004
            
            // Test 7: Year 0 (divisible by 400)
            check_leap_year(32'h00000000, 1); // 0
            
            // Test 8: Year 100 (century, not divisible by 400)
            check_leap_year(32'h00000064, 0); // 100
            
            // Test 9: Year 400 (divisible by 400)
            check_leap_year(32'h00000190, 1); // 400
            
            // Test 10: Year 1999 (non-leap)
            check_leap_year(32'h000007CF, 0); // 1999
        end
    endtask
    
endmodule
