`timescale 1ns/1ps

module tb_REQ_LEAP_YEAR_CALCULATION;
    // DUT interface signals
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
    
    // Test control
    integer test_count = 0;
    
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
    
    // Task: Set date and verify leap year behavior
    task test_leap_year(input [15:0] year, input string test_name, input bit expected_leap);
        reg [31:0] read_data;
        reg [15:0] read_year;
        reg [4:0] read_month;
        reg [4:0] read_day;
        reg [31:0] write_data;
        begin
            // Set date to Jan 1 of target year
            // Format: year in bits [31:16], month in bits [12:8], day in bits [4:0]
            write_data = {year, 5'd1, 5'd1};
            wb_write(write_data);
            
            // Read back and verify
            wb_read(read_data);
            read_year = read_data[31:16];
            read_month = read_data[12:8];
            read_day = read_data[4:0];
            
            if (read_year !== year) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] %s: Year write/read mismatch. Expected %0d, got %0d", 
                       test_name, year, read_year);
            end
            
            // Test leap year behavior by checking February days
            // Set to Feb 28 of target year
            write_data = {year, 5'd2, 5'd28};
            wb_write(write_data);
            
            // Apply one day pulse
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
            
            // Read back date
            wb_read(read_data);
            read_year = read_data[31:16];
            read_month = read_data[12:8];
            read_day = read_data[4:0];
            
            if (expected_leap) begin
                // Leap year: Feb 28 -> Feb 29
                if (read_month !== 5'd2 || read_day !== 5'd29) begin
                    $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] %s: Expected Feb 29 after Feb 28 in leap year %0d, got month=%0d day=%0d",
                           test_name, year, read_month, read_day);
                end
                
                // Apply another day pulse: Feb 29 -> Mar 1
                @(negedge i_clk);
                i_ppd = 1;
                @(posedge i_clk);
                @(negedge i_clk);
                i_ppd = 0;
                
                wb_read(read_data);
                read_year = read_data[31:16];
                read_month = read_data[12:8];
                read_day = read_data[4:0];
                
                if (read_month !== 5'd3 || read_day !== 5'd1) begin
                    $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] %s: Expected Mar 1 after Feb 29 in leap year %0d, got month=%0d day=%0d",
                           test_name, year, read_month, read_day);
                end
            end else begin
                // Non-leap year: Feb 28 -> Mar 1
                if (read_month !== 5'd3 || read_day !== 5'd1) begin
                    $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] %s: Expected Mar 1 after Feb 28 in non-leap year %0d, got month=%0d day=%0d",
                           test_name, year, read_month, read_day);
                end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Initial test sequence
    initial begin
        // Wait for initialization
        #20;
        
        // Test 1: Regular leap year (divisible by 4, not by 100)
        test_leap_year(16'd2024, "Regular leap year 2024", 1);
        
        // Test 2: Century leap year (divisible by 400)
        test_leap_year(16'd2000, "Century leap year 2000", 1);
        
        // Test 3: Century non-leap year (divisible by 100, not by 400)
        test_leap_year(16'd1900, "Century non-leap year 1900", 0);
        
        // Test 4: Non-leap year (not divisible by 4)
        test_leap_year(16'd2023, "Non-leap year 2023", 0);
        
        // Test 5: Additional edge cases
        // Year 0 (divisible by 400)
        test_leap_year(16'd0, "Year 0", 1);
        
        // Year 4 (divisible by 4, not century)
        test_leap_year(16'd4, "Year 4", 1);
        
        // Year 100 (century, not divisible by 400)
        test_leap_year(16'd100, "Year 100", 0);
        
        // Year 400 (divisible by 400)
        test_leap_year(16'd400, "Year 400", 1);
        
        // Year 2100 (century, not divisible by 400)
        test_leap_year(16'd2100, "Year 2100", 0);
        
        // Year 2400 (divisible by 400)
        test_leap_year(16'd2400, "Year 2400", 1);
        
        // Verify stall signal is always 0
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] o_wb_stall should always be 0");
        end
        
        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Test timeout");
    end

endmodule
