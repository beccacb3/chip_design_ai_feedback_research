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
    reg [31:0] expected_data;
    reg [31:0] write_data;
    integer test_count = 0;
    
    // Task to perform Wishbone read
    task wb_read;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            // Check ack asserted
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack not asserted during read operation");
            end
            // Check stall deasserted
            if (o_wb_stall !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal not deasserted");
            end
            // Capture data
            expected_data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            #1;
        end
    endtask
    
    // Task to perform Wishbone write
    task wb_write;
        input [31:0] write_data_in;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = write_data_in;
            @(posedge i_clk);
            #1;
            // Check ack asserted
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack not asserted during write operation");
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
            #1;
        end
    endtask
    
    // Task to check read data format
    task check_read_format;
        input [31:0] actual_data;
        input [15:0] exp_year;
        input [7:0] exp_month;
        input [7:0] exp_day;
        reg [31:0] expected;
        begin
            expected = {2'h0, exp_year, 3'h0, exp_month, 2'h0, exp_day};
            if (actual_data !== expected) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Data format mismatch. Expected: %h, Got: %h", expected, actual_data);
            end
        end
    endtask
    
    // Task to write date using correct format
    task write_date;
        input [15:0] year;
        input [7:0] month;
        input [7:0] day;
        reg [31:0] wdata;
        begin
            // Write format: {year[15:0], month[7:0], day[7:0]}
            wdata = {year, month, day};
            wb_write(wdata);
            // Wait for write to settle
            repeat (2) @(posedge i_clk);
            #1;
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h0;
        
        // Wait for reset/initialization
        repeat (2) @(posedge i_clk);
        #1;
        
        // Test 1: Initial read operation (read_operation)
        // Write known date first: year=2024, month=2, day=29 (leap year)
        write_date(16'd2024, 8'd2, 8'd29);
        
        // Perform read
        wb_read();
        // Check format: year=2024, month=2, day=29
        check_read_format(expected_data, 16'd2024, 8'd2, 8'd29);
        test_count++;
        
        // Test 2: Ack asserted during read (ack_asserted)
        // Already checked in wb_read task, but verify again explicitly
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack not asserted during read operation");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        #1;
        test_count++;
        
        // Test 3: No stall (no_stall)
        // Check stall is always deasserted
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal not deasserted");
        end
        test_count++;
        
        // Test 4: Read after date increment
        // Apply pulse per day
        @(negedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        #1;
        i_ppd = 0;
        @(posedge i_clk);
        #1;
        
        // Read should show March 1, 2024 (after Feb 29 in leap year)
        wb_read();
        check_read_format(expected_data, 16'd2024, 8'd3, 8'd1);
        test_count++;
        
        // Test 5: Read with different date (non-leap year)
        // Write year=2023, month=12, day=31
        write_date(16'd2023, 8'd12, 8'd31);
        
        wb_read();
        check_read_format(expected_data, 16'd2023, 8'd12, 8'd31);
        test_count++;
        
        // Test 6: Read after year rollover
        @(negedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        #1;
        i_ppd = 0;
        @(posedge i_clk);
        #1;
        
        // Should be Jan 1, 2024
        wb_read();
        check_read_format(expected_data, 16'd2024, 8'd1, 8'd1);
        test_count++;
        
        // Test 7: Verify stall remains deasserted during idle
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal not deasserted during idle");
        end
        test_count++;
        
        // Test 8: Read with no bus activity
        i_wb_cyc = 0;
        i_wb_stb = 0;
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack should be deasserted when no bus cycle");
        end
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WISHBONE_READ] Test timeout");
    end

endmodule
