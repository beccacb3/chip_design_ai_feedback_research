module tb_REQ_YEAR_BCD_VALIDATION;
    // DUT signals
    logic i_clk = 0;
    logic i_ppd = 0;
    logic i_wb_cyc = 0;
    logic i_wb_stb = 0;
    logic i_wb_we = 0;
    logic [31:0] i_wb_data = 32'h0;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [31:0] o_wb_data;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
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
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
        end
    endtask
    
    // Task to perform Wishbone read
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
    
    // Task to check year BCD validation
    task check_year_bcd(input [31:0] write_data, input string scenario);
        reg [31:0] read_data;
        reg [3:0] ones, tens, hundreds;
        reg [3:0] exp_ones, exp_tens, exp_hundreds;
        begin
            // Perform write
            wb_write(write_data);
            
            // Read back
            wb_read(read_data);
            
            // Extract BCD digits from read data (year is bits [31:16])
            ones = read_data[19:16];
            tens = read_data[23:20];
            hundreds = read_data[27:24];
            
            // Calculate expected values
            exp_ones = write_data[19:16] > 4'd9 ? 4'd0 : write_data[19:16];
            exp_tens = write_data[23:20] > 4'd9 ? 4'd0 : write_data[23:20];
            exp_hundreds = write_data[27:24] > 4'd9 ? 4'd0 : write_data[27:24];
            
            // Check each digit
            if (ones !== exp_ones) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: ones digit mismatch, expected %0d, got %0d", 
                       scenario, exp_ones, ones);
            end
            if (tens !== exp_tens) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: tens digit mismatch, expected %0d, got %0d", 
                       scenario, exp_tens, tens);
            end
            if (hundreds !== exp_hundreds) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: hundreds digit mismatch, expected %0d, got %0d", 
                       scenario, exp_hundreds, hundreds);
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Wait for reset/initialization
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Test 1: year_ones_invalid - ones digit = 10 (0xA)
        // Write year = 0x0A00 (ones=10, tens=0, hundreds=0)
        check_year_bcd(32'h00000A00, "year_ones_invalid");
        
        // Test 2: year_tens_invalid - tens digit = 12 (0xC)
        // Write year = 0x0C00 (ones=0, tens=12, hundreds=0)
        check_year_bcd(32'h0000C000, "year_tens_invalid");
        
        // Test 3: year_hundreds_invalid - hundreds digit = 15 (0xF)
        // Write year = 0x0F00 (ones=0, tens=0, hundreds=15)
        check_year_bcd(32'h0000F000, "year_hundreds_invalid");
        
        // Test 4: Multiple invalid digits simultaneously
        // Write year = 0x0AAA (ones=10, tens=10, hundreds=10)
        check_year_bcd(32'h0000AAAA, "multiple_invalid_digits");
        
        // Test 5: Valid BCD digits should remain unchanged
        // Write year = 0x1234 (ones=4, tens=3, hundreds=2)
        check_year_bcd(32'h00001234, "valid_bcd_digits");
        
        // Test 6: Boundary values - digit = 9 should be valid
        // Write year = 0x0999 (ones=9, tens=9, hundreds=9)
        check_year_bcd(32'h00000999, "boundary_valid_digits");
        
        // Test 7: All digits invalid
        // Write year = 0x0FFF (ones=15, tens=15, hundreds=15)
        check_year_bcd(32'h0000FFFF, "all_digits_invalid");
        
        // Test 8: Mixed valid/invalid
        // Write year = 0x0A1B (ones=11, tens=1, hundreds=10)
        check_year_bcd(32'h0000A1B, "mixed_valid_invalid");
        
        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end
    
    // Monitor for unexpected ack behavior
    always @(posedge i_clk) begin
        if (o_wb_ack && !i_wb_cyc) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Unexpected ack without cycle");
        end
    end
    
endmodule
