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
    reg [31:0] read_data;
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
            read_data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            #1;
        end
    endtask
    
    // Task to check read data format
    task check_read_format;
        input [31:0] actual_data;
        reg [15:0] year;
        reg [7:0] month;
        reg [7:0] day;
        reg [31:0] expected;
        begin
            // Extract fields from actual data
            year = actual_data[28:13];
            month = actual_data[10:5];
            day = actual_data[3:0];
            
            // Reconstruct expected format: {2'h0, r_year, 3'h0, r_mon, 2'h0, r_day}
            expected = {2'h0, year, 3'h0, month, 2'h0, day};
            
            if (actual_data !== expected) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Data format mismatch. Expected: %h, Got: %h", expected, actual_data);
            end
            
            // Verify field widths and ranges
            if (day > 8'd31) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Day value out of range: %0d", day);
            end
            if (month > 8'd12 || month == 8'd0) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Month value out of range: %0d", month);
            end
            if (year > 16'd9999) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Year value out of range: %0d", year);
            end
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
        
        // Wait for initialization
        repeat (2) @(posedge i_clk);
        #1;
        
        // Test 1: Read operation with valid bus cycle
        wb_read();
        check_read_format(read_data);
        test_count++;
        
        // Test 2: Ack asserted during read (explicit check)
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
        
        // Test 3: No stall during active read
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal not deasserted during read");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        #1;
        test_count++;
        
        // Test 4: No stall during idle
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal not deasserted during idle");
        end
        test_count++;
        
        // Test 5: Ack deasserted when no bus cycle
        i_wb_cyc = 0;
        i_wb_stb = 0;
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack should be deasserted when no bus cycle");
        end
        test_count++;
        
        // Test 6: Read after date increment (verify format consistency)
        @(negedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        #1;
        i_ppd = 0;
        @(posedge i_clk);
        #1;
        
        wb_read();
        check_read_format(read_data);
        test_count++;
        
        // Test 7: Multiple consecutive reads
        wb_read();
        check_read_format(read_data);
        wb_read();
        check_read_format(read_data);
        test_count++;
        
        // Test 8: Read with only cyc asserted (no stb)
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack should not assert without strobe");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        #1;
        test_count++;
        
        // Test 9: Read with only stb asserted (no cyc)
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack should not assert without cycle");
        end
        @(negedge i_clk);
        i_wb_stb = 0;
        #1;
        test_count++;
        
        // Test 10: Verify stall remains deasserted after all operations
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal not deasserted after operations");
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
