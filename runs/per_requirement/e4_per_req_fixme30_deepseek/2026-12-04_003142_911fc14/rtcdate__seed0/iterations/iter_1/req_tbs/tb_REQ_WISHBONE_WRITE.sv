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
    
    // Task to perform Wishbone write
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            // Wait for ack
            wait(o_wb_ack == 1);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            // Small delay for DUT to settle
            #1;
        end
    endtask
    
    // Task to check current date
    task check_date(input string test_name);
        begin
            @(negedge i_clk);
            #1; // Allow combinational logic to settle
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
    
    // Task to initialize DUT to known state
    task init_dut();
        begin
            // First read current state to understand DUT initialization
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            wait(o_wb_ack == 1);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            // Set expected values based on DUT's current state
            exp_day = o_wb_data[5:0];
            exp_mon = o_wb_data[12:8];
            exp_year = o_wb_data[29:16];
            
            // Now write known values
            exp_day = 6'd15;
            exp_mon = 5'd6;
            exp_year = 14'd2024;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("init");
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for reset/initialization
        #20;
        
        // Initialize DUT
        init_dut();
        
        // Test write_day
        begin
            exp_day = 6'd20;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_day");
        end
        
        // Test write_month
        begin
            exp_mon = 5'd12;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_month");
        end
        
        // Test write_year
        begin
            exp_year = 14'd2030;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_year");
        end
        
        // Test write_day_disabled (day byte = 0xFF)
        begin
            reg [31:0] write_data;
            write_data = {exp_year, 3'b0, exp_mon, 3'b0, 6'h3F}; // day = 0x3F (bits 5:0 all 1)
            wb_write(write_data);
            check_date("write_day_disabled");
        end
        
        // Test write_month_disabled (month byte = 0xFF)
        begin
            reg [31:0] write_data;
            write_data = {exp_year, 3'b0, 5'h1F, 3'b0, exp_day}; // month = 0x1F (bits 12:8 all 1)
            wb_write(write_data);
            check_date("write_month_disabled");
        end
        
        // Test write_year_disabled (year byte = 0xFF)
        begin
            reg [31:0] write_data;
            write_data = {14'h3FFF, 3'b0, exp_mon, 3'b0, exp_day}; // year = 0x3FFF (bits 29:16 all 1)
            wb_write(write_data);
            check_date("write_year_disabled");
        end
        
        // Test write_all_disabled (all bytes = 0xFF)
        begin
            reg [31:0] write_data;
            write_data = {14'h3FFF, 3'b0, 5'h1F, 3'b0, 6'h3F}; // all disabled
            wb_write(write_data);
            check_date("write_all_disabled");
        end
        
        // Test boundary values
        begin
            // Test day boundary
            exp_day = 6'd1;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_day_min");
            
            exp_day = 6'd31;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_day_max");
            
            // Test month boundary
            exp_mon = 5'd1;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_month_min");
            
            exp_mon = 5'd12;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_month_max");
            
            // Test year boundary
            exp_year = 14'd0;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_year_min");
            
            exp_year = 14'd9999;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_year_max");
        end
        
        // Test invalid values (should be corrected by DUT)
        begin
            // Test invalid day (0)
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, 6'd0});
            // DUT should correct to valid day (1)
            exp_day = 6'd1;
            check_date("write_invalid_day_zero");
            
            // Test invalid day (32)
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, 6'd32});
            // DUT should correct to valid day (1)
            exp_day = 6'd1;
            check_date("write_invalid_day_32");
            
            // Test invalid month (0)
            wb_write({exp_year, 3'b0, 5'd0, 3'b0, exp_day});
            // DUT should correct to valid month (1)
            exp_mon = 5'd1;
            check_date("write_invalid_month_zero");
            
            // Test invalid month (13)
            wb_write({exp_year, 3'b0, 5'd13, 3'b0, exp_day});
            // DUT should correct to valid month (1)
            exp_mon = 5'd1;
            check_date("write_invalid_month_13");
        end
        
        // Test partial updates
        begin
            // Write only day, keep month and year
            exp_day = 6'd10;
            wb_write({14'h3FFF, 3'b0, 5'h1F, 3'b0, exp_day}); // year and month disabled
            check_date("write_only_day");
            
            // Write only month, keep day and year
            exp_mon = 5'd7;
            wb_write({14'h3FFF, 3'b0, exp_mon, 3'b0, 6'h3F}); // year and day disabled
            check_date("write_only_month");
            
            // Write only year, keep day and month
            exp_year = 14'd2040;
            wb_write({exp_year, 3'b0, 5'h1F, 3'b0, 6'h3F}); // month and day disabled
            check_date("write_only_year");
        end
        
        // Test simultaneous write of all fields
        begin
            exp_day = 6'd25;
            exp_mon = 5'd3;
            exp_year = 14'd2025;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_all_fields");
        end
        
        // Test write with ppd pulse (should not affect write)
        begin
            exp_day = 6'd26;
            exp_mon = 5'd4;
            exp_year = 14'd2026;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            check_date("write_before_ppd");
            
            // Pulse ppd
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
            
            // Date should have incremented
            exp_day = 6'd27;
            check_date("after_ppd");
        end
        
        // Test write during ppd pulse
        begin
            @(negedge i_clk);
            i_ppd = 1;
            exp_day = 6'd5;
            exp_mon = 5'd8;
            exp_year = 14'd2035;
            wb_write({exp_year, 3'b0, exp_mon, 3'b0, exp_day});
            @(negedge i_clk);
            i_ppd = 0;
            check_date("write_during_ppd");
        end
        
        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Testbench timeout");
    end

endmodule
