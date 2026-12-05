module tb_REQ_YEAR_INCREMENT;
    // DUT signals
    logic i_clk = 0;
    logic i_ppd = 0;
    logic i_wb_cyc = 0;
    logic i_wb_stb = 0;
    logic i_wb_we = 0;
    logic [31:0] i_wb_data = 0;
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
    logic [31:0] expected_data;
    int test_num = 0;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task: Write date via Wishbone
    // Format: year[13:0] in bits [13:0], month[7:0] in bits [15:8], day[7:0] in bits [23:16]
    task wb_write(input [31:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(posedge i_clk);
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_cyc = 0;
        @(posedge i_clk);
    endtask
    
    // Task: Read date via Wishbone
    task wb_read(output [31:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        data = o_wb_data;
        i_wb_stb = 0;
        i_wb_cyc = 0;
        @(posedge i_clk);
    endtask
    
    // Task: Apply one day pulse
    task apply_ppd();
        @(posedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge i_clk);
    endtask
    
    // Task: Check year value
    task check_year(input [13:0] expected_year, input string scenario);
        logic [31:0] read_data;
        logic [13:0] actual_year;
        wb_read(read_data);
        // Extract year from bits [13:0] as per specification
        actual_year = read_data[13:0];
        if (actual_year !== expected_year) begin
            $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s - Expected year %04d, got %04d", 
                   scenario, expected_year, actual_year);
        end
    endtask
    
    // Task: Setup date to Dec 31 of given year
    task setup_dec31(input [13:0] year);
        logic [31:0] write_data;
        // Format: year[13:0] in bits [13:0], month[7:0] in bits [15:8], day[7:0] in bits [23:16]
        write_data = (31 << 16) | (12 << 8) | year;
        wb_write(write_data);
        // Verify write was successful
        check_year(year, "setup_dec31");
    endtask
    
    // Task: Test year increment from specific year
    task test_year_increment(input [13:0] start_year, input [13:0] expected_year, input string scenario);
        logic [31:0] read_data;
        logic [13:0] actual_year;
        
        // Setup Dec 31 of start year
        setup_dec31(start_year);
        
        // Apply day pulse to cross year boundary
        apply_ppd();
        
        // Check year incremented
        check_year(expected_year, scenario);
        
        // Verify day and month reset to Jan 1
        wb_read(read_data);
        if (read_data[23:16] !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s - Day should be 1 after year increment, got %02d", 
                   scenario, read_data[23:16]);
        end
        if (read_data[15:8] !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s - Month should be 1 after year increment, got %02d", 
                   scenario, read_data[15:8]);
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Wait for reset/initialization
        repeat (4) @(posedge i_clk);
        
        // Test 1: Year ones digit increment (2009 -> 2010)
        test_num++;
        test_year_increment(14'h2009, 14'h2010, "year_ones_increment");
        
        // Test 2: Year tens digit increment (2019 -> 2020)
        test_num++;
        test_year_increment(14'h2019, 14'h2020, "year_tens_increment");
        
        // Test 3: Year hundreds digit increment (2099 -> 2100)
        test_num++;
        test_year_increment(14'h2099, 14'h2100, "year_hundreds_increment");
        
        // Test 4: Year thousands digit increment (9999 -> 0000)
        test_num++;
        test_year_increment(14'h9999, 14'h0000, "year_thousands_increment");
        
        // All tests passed
        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Testbench timeout");
    end

endmodule
