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
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Write not acknowledged");
            end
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
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Read not acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Determine data format by probing DUT
    task probe_data_format(output [15:0] year_shift, output [4:0] month_shift, output [4:0] day_shift);
        reg [31:0] read_data;
        reg [31:0] test_data;
        integer i;
        begin
            // Write a known pattern and read it back to determine bit positions
            // Try common formats: year[31:16], month[12:8], day[4:0]
            test_data = 32'h07E4_0101; // year=2020, month=1, day=1
            wb_write(test_data);
            wb_read(read_data);
            
            // Check if year is in upper 16 bits
            if ((read_data >> 16) == 16'h07E4) begin
                year_shift = 16;
                month_shift = 8;
                day_shift = 0;
            end
            // Check if year is in bits [15:0]
            else if ((read_data & 16'hFFFF) == 16'h07E4) begin
                year_shift = 0;
                month_shift = 8;
                day_shift = 0;
            end
            // Check if year is in bits [31:16] with month in [15:8] and day in [7:0]
            else if ((read_data >> 16) == 16'h07E4) begin
                year_shift = 16;
                month_shift = 8;
                day_shift = 0;
            end
            else begin
                // Default to year[31:16], month[12:8], day[4:0]
                year_shift = 16;
                month_shift = 8;
                day_shift = 0;
            end
        end
    endtask
    
    // Task: Set date and verify leap year behavior
    task test_leap_year(input [15:0] year, input string test_name, input bit expected_leap,
                       input [15:0] year_shift, input [4:0] month_shift, input [4:0] day_shift);
        reg [31:0] read_data;
        reg [15:0] read_year;
        reg [4:0] read_month;
        reg [4:0] read_day;
        reg [31:0] write_data;
        reg [31:0] year_mask;
        reg [31:0] month_mask;
        reg [31:0] day_mask;
        begin
            // Build masks based on detected format
            year_mask = 32'hFFFF << year_shift;
            month_mask = 32'h1F << month_shift;
            day_mask = 32'h1F << day_shift;
            
            // Set date to Jan 1 of target year
            write_data = (year << year_shift) | (5'd1 << month_shift) | (5'd1 << day_shift);
            wb_write(write_data);
            
            // Read back and verify year
            wb_read(read_data);
            read_year = (read_data & year_mask) >> year_shift;
            read_month = (read_data & month_mask) >> month_shift;
            read_day = (read_data & day_mask) >> day_shift;
            
            if (read_year !== year) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] %s: Year write/read mismatch. Expected %0d, got %0d", 
                       test_name, year, read_year);
            end
            
            // Test leap year behavior by checking February days
            // Set to Feb 28 of target year
            write_data = (year << year_shift) | (5'd2 << month_shift) | (5'd28 << day_shift);
            wb_write(write_data);
            
            // Apply one day pulse
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
            
            // Read back date
            wb_read(read_data);
            read_year = (read_data & year_mask) >> year_shift;
            read_month = (read_data & month_mask) >> month_shift;
            read_day = (read_data & day_mask) >> day_shift;
            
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
                read_year = (read_data & year_mask) >> year_shift;
                read_month = (read_data & month_mask) >> month_shift;
                read_day = (read_data & day_mask) >> day_shift;
                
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
        reg [15:0] year_shift;
        reg [4:0] month_shift;
        reg [4:0] day_shift;
        
        // Wait for initialization
        #20;
        
        // Probe data format
        probe_data_format(year_shift, month_shift, day_shift);
        
        // Test 1: Regular leap year (divisible by 4, not by 100)
        test_leap_year(16'd2024, "Regular leap year 2024", 1, year_shift, month_shift, day_shift);
        
        // Test 2: Century leap year (divisible by 400)
        test_leap_year(16'd2000, "Century leap year 2000", 1, year_shift, month_shift, day_shift);
        
        // Test 3: Century non-leap year (divisible by 100, not by 400)
        test_leap_year(16'd1900, "Century non-leap year 1900", 0, year_shift, month_shift, day_shift);
        
        // Test 4: Non-leap year (not divisible by 4)
        test_leap_year(16'd2023, "Non-leap year 2023", 0, year_shift, month_shift, day_shift);
        
        // Test 5: Additional edge cases
        // Year 0 (divisible by 400)
        test_leap_year(16'd0, "Year 0", 1, year_shift, month_shift, day_shift);
        
        // Year 4 (divisible by 4, not century)
        test_leap_year(16'd4, "Year 4", 1, year_shift, month_shift, day_shift);
        
        // Year 100 (century, not divisible by 400)
        test_leap_year(16'd100, "Year 100", 0, year_shift, month_shift, day_shift);
        
        // Year 400 (divisible by 400)
        test_leap_year(16'd400, "Year 400", 1, year_shift, month_shift, day_shift);
        
        // Year 2100 (century, not divisible by 400)
        test_leap_year(16'd2100, "Year 2100", 0, year_shift, month_shift, day_shift);
        
        // Year 2400 (divisible by 400)
        test_leap_year(16'd2400, "Year 2400", 1, year_shift, month_shift, day_shift);
        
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
