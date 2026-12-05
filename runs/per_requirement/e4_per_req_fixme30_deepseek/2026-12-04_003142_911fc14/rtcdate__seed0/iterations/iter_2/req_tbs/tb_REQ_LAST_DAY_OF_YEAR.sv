`timescale 1ns/1ps

module tb_REQ_LAST_DAY_OF_YEAR;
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
    
    // Task to perform Wishbone write with proper handshaking
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            // Wait for acknowledgment
            wait(o_wb_ack === 1'b1);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            // Wait for ack to deassert
            @(negedge i_clk);
        end
    endtask
    
    // Task to perform Wishbone read with proper handshaking
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            // Wait for acknowledgment
            wait(o_wb_ack === 1'b1);
            data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            // Wait for ack to deassert
            @(negedge i_clk);
        end
    endtask
    
    // Task to set date via Wishbone and verify it was written
    task set_date(input [7:0] day, input [7:0] month, input [15:0] year);
        reg [31:0] wb_data;
        reg [31:0] read_data;
        reg [7:0] read_day, read_mon;
        reg [15:0] read_year;
        begin
            wb_data = {year[15:0], month[7:0], day[7:0]};
            wb_write(wb_data);
            
            // Read back and verify the write was accepted
            wb_read(read_data);
            read_day = read_data[7:0];
            read_mon = read_data[15:8];
            read_year = read_data[31:16];
            
            if (read_day !== day || read_mon !== month || read_year !== year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Date write verification failed. Wrote day=%0d mon=%0d year=%0d, Read day=%0d mon=%0d year=%0d",
                       day, month, year, read_day, read_mon, read_year);
            end
        end
    endtask
    
    // Task to apply one day pulse
    task apply_ppd();
        begin
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task to check last_day_of_year behavior
    task check_last_day_of_year(input [7:0] day, input [7:0] month, input [15:0] year,
                                input expect_year_inc);
        reg [31:0] read_data;
        reg [7:0] read_day, read_mon;
        reg [15:0] read_year;
        reg [15:0] expected_year;
        begin
            // Set the date and verify it was written
            set_date(day, month, year);
            
            // Apply one day pulse
            apply_ppd();
            
            // Read back the date
            wb_read(read_data);
            read_day = read_data[7:0];
            read_mon = read_data[15:8];
            read_year = read_data[31:16];
            
            if (expect_year_inc) begin
                // Should be Jan 1 of next year
                expected_year = year + 16'd1;
                if (read_day !== 8'd1 || read_mon !== 8'd1 || 
                    read_year !== expected_year) begin
                    $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] December 31 should increment to Jan 1 next year. Got day=%0d mon=%0d year=%0d", 
                           read_day, read_mon, read_year);
                end
            end else begin
                // Should not be Jan 1 of next year
                expected_year = year + 16'd1;
                if (read_day === 8'd1 && read_mon === 8'd1 && 
                    read_year === expected_year) begin
                    $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Non-December date incorrectly incremented year");
                end
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for initial state
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Scenario: december_last_day
        // Test Dec 31 in a non-leap year (2023)
        check_last_day_of_year(8'd31, 8'd12, 16'd2023, 1);
        
        // Test Dec 31 in a leap year (2024)
        check_last_day_of_year(8'd31, 8'd12, 16'd2024, 1);
        
        // Test Dec 31 in a century non-leap year (1900)
        check_last_day_of_year(8'd31, 8'd12, 16'd1900, 1);
        
        // Test Dec 31 in a century leap year (2000)
        check_last_day_of_year(8'd31, 8'd12, 16'd2000, 1);
        
        // Scenario: not_december
        // Test Jan 31 (not December)
        check_last_day_of_year(8'd31, 8'd1, 16'd2023, 0);
        
        // Test Feb 28 (not December, non-leap year)
        check_last_day_of_year(8'd28, 8'd2, 16'd2023, 0);
        
        // Test Feb 29 (not December, leap year)
        check_last_day_of_year(8'd29, 8'd2, 16'd2024, 0);
        
        // Test Mar 31 (not December)
        check_last_day_of_year(8'd31, 8'd3, 16'd2023, 0);
        
        // Test Apr 30 (not December)
        check_last_day_of_year(8'd30, 8'd4, 16'd2023, 0);
        
        // Test May 31 (not December)
        check_last_day_of_year(8'd31, 8'd5, 16'd2023, 0);
        
        // Test Jun 30 (not December)
        check_last_day_of_year(8'd30, 8'd6, 16'd2023, 0);
        
        // Test Jul 31 (not December)
        check_last_day_of_year(8'd31, 8'd7, 16'd2023, 0);
        
        // Test Aug 31 (not December)
        check_last_day_of_year(8'd31, 8'd8, 16'd2023, 0);
        
        // Test Sep 30 (not December)
        check_last_day_of_year(8'd30, 8'd9, 16'd2023, 0);
        
        // Test Oct 31 (not December)
        check_last_day_of_year(8'd31, 8'd10, 16'd2023, 0);
        
        // Test Nov 30 (not December)
        check_last_day_of_year(8'd30, 8'd11, 16'd2023, 0);
        
        // Test mid-month dates (not last day)
        check_last_day_of_year(8'd15, 8'd12, 16'd2023, 0);
        check_last_day_of_year(8'd1, 8'd12, 16'd2023, 0);
        
        // All checks passed
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Simulation timeout");
    end

endmodule
