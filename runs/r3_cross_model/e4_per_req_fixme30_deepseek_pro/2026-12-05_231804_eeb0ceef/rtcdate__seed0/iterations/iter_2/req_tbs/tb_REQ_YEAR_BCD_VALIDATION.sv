module tb_REQ_YEAR_BCD_VALIDATION;

    // DUT signals
    logic        i_clk;
    logic        i_ppd;
    logic        i_wb_cyc;
    logic        i_wb_stb;
    logic        i_wb_we;
    logic [31:0] i_wb_data;
    logic        o_wb_ack;
    wire         o_wb_stall;
    wire  [31:0] o_wb_data;

    // DUT instantiation
    rtcdate dut (
        .i_clk      (i_clk),
        .i_ppd      (i_ppd),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data)
    );

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Wishbone write task
    task automatic wb_write(input logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Extract year field from o_wb_data (bits 31:16)
    function automatic logic [15:0] get_year_field(input logic [31:0] data);
        return data[31:16];
    endfunction

    // Extract BCD digits from the 16-bit year field
    // The DUT packs year as: {4'h0, hundreds[3:0], tens[3:0], ones[3:0]}
    //   bits 15:12 = unused (0)
    //   bits 11:8  = hundreds
    //   bits 7:4   = tens
    //   bits 3:0   = ones
    function automatic logic [3:0] get_year_ones(input logic [15:0] year_field);
        return year_field[3:0];
    endfunction

    function automatic logic [3:0] get_year_tens(input logic [15:0] year_field);
        return year_field[7:4];
    endfunction

    function automatic logic [3:0] get_year_hundreds(input logic [15:0] year_field);
        return year_field[11:8];
    endfunction

    // Build a 32-bit wb_data value from day, month, year digits
    function automatic logic [31:0] build_wb_data(
        input logic [3:0] hundreds, tens, ones,
        input logic [7:0] month, day
    );
        logic [15:0] year_field;
        year_field = {4'h0, hundreds, tens, ones};
        return {year_field, month, day};
    endfunction

    // Test procedure
    initial begin
        logic [31:0] read_data;
        logic [15:0] year_field;
        logic [3:0]  ones, tens, hundreds;

        // Initialize signals
        i_clk    = 1'b0;
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'd0;

        // Wait a few cycles for reset/initialization
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // First, write a known valid year to establish a baseline
        // and verify the digit mapping: year=0x0123 (hundreds=1, tens=2, ones=3)
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd1, 4'd2, 4'd3, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (ones != 4'd3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] mapping_check_ones: expected 3, got %d", ones);
        end
        if (tens != 4'd2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] mapping_check_tens: expected 2, got %d", tens);
        end
        if (hundreds != 4'd1) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] mapping_check_hundreds: expected 1, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Test 1: year_ones_invalid
        // Write a year with ones digit > 9 (e.g., 0xA = 10)
        // Expected: ones digit reset to 0, other digits unchanged
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd1, 4'd2, 4'd10, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (ones != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: expected ones=0, got %d", ones);
        end
        if (tens != 4'd2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid_tens_unchanged: expected tens=2, got %d", tens);
        end
        if (hundreds != 4'd1) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid_hundreds_unchanged: expected hundreds=1, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Test 2: year_tens_invalid
        // Write a year with tens digit > 9 (e.g., 0xB = 11)
        // Expected: tens digit reset to 0, other digits unchanged
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd1, 4'd11, 4'd3, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (tens != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got %d", tens);
        end
        if (ones != 4'd3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid_ones_unchanged: expected ones=3, got %d", ones);
        end
        if (hundreds != 4'd1) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid_hundreds_unchanged: expected hundreds=1, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Test 3: year_hundreds_invalid
        // Write a year with hundreds digit > 9 (e.g., 0xC = 12)
        // Expected: hundreds digit reset to 0, other digits unchanged
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd12, 4'd2, 4'd3, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (hundreds != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: expected hundreds=0, got %d", hundreds);
        end
        if (ones != 4'd3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid_ones_unchanged: expected ones=3, got %d", ones);
        end
        if (tens != 4'd2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid_tens_unchanged: expected tens=2, got %d", tens);
        end

        // ------------------------------------------------------------
        // Test 4: Multiple invalid digits simultaneously
        // Write year with all three digits invalid (0xF, 0xE, 0xD)
        // Expected: all invalid digits reset to 0
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd15, 4'd14, 4'd13, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (ones != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid_ones: expected ones=0, got %d", ones);
        end
        if (tens != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid_tens: expected tens=0, got %d", tens);
        end
        if (hundreds != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid_hundreds: expected hundreds=0, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Test 5: Valid BCD digits should remain unchanged
        // Write year=0x999 (all valid 9's)
        // Expected: no reset
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd9, 4'd9, 4'd9, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (ones != 4'd9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_ones: expected ones=9, got %d", ones);
        end
        if (tens != 4'd9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_tens: expected tens=9, got %d", tens);
        end
        if (hundreds != 4'd9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_hundreds: expected hundreds=9, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Test 6: Validation happens on every clock cycle
        // Write valid year, then write invalid year, verify immediate correction
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd5, 4'd5, 4'd5, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (ones != 4'd5 || tens != 4'd5 || hundreds != 4'd5) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] pre_invalid_check: expected all 5s");
        end

        // Now write invalid year (A=10, B=11, C=12)
        wb_write(build_wb_data(4'd12, 4'd11, 4'd10, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        ones     = get_year_ones(year_field);
        tens     = get_year_tens(year_field);
        hundreds = get_year_hundreds(year_field);
        if (ones != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_ones: expected ones=0, got %d", ones);
        end
        if (tens != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_tens: expected tens=0, got %d", tens);
        end
        if (hundreds != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_hundreds: expected hundreds=0, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Test 7: Boundary values - digit exactly 9 should be valid
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd9, 4'd0, 4'd0, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        hundreds = get_year_hundreds(year_field);
        if (hundreds != 4'd9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] boundary_9: expected hundreds=9, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Test 8: Boundary values - digit 10 (0xA) should be reset
        // ------------------------------------------------------------
        wb_write(build_wb_data(4'd10, 4'd0, 4'd0, 8'h01, 8'h01));
        @(posedge i_clk);  // Allow BCD validation to settle
        wb_read(read_data);
        year_field = get_year_field(read_data);
        hundreds = get_year_hundreds(year_field);
        if (hundreds != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] boundary_10: expected hundreds=0, got %d", hundreds);
        end

        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

endmodule
