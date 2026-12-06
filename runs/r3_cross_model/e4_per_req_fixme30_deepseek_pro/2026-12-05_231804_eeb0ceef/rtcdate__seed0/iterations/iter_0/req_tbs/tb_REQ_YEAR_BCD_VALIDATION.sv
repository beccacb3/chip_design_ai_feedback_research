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

    // Helper to extract BCD digits from year field
    // o_wb_data format: {year[15:0], month[7:0], day[7:0]}
    // Year is 16 bits: hundreds (bits 15:12), tens (bits 11:8), ones (bits 7:4), unused (bits 3:0)
    function automatic logic [3:0] get_year_ones(input logic [31:0] data);
        return data[7:4];
    endfunction

    function automatic logic [3:0] get_year_tens(input logic [31:0] data);
        return data[11:8];
    endfunction

    function automatic logic [3:0] get_year_hundreds(input logic [31:0] data);
        return data[15:12];
    endfunction

    // Check that a BCD digit is valid (0-9)
    function automatic logic is_bcd_valid(input logic [3:0] digit);
        return (digit <= 4'd9);
    endfunction

    // Test procedure
    initial begin
        logic [31:0] read_data;
        logic [3:0]  ones, tens, hundreds;

        // Initialize signals
        i_clk    = 1'b0;
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'd0;

        // Wait a few cycles for reset/initialization
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: year_ones_invalid
        // Write a year with ones digit > 9 (e.g., 0x00A = 10)
        // Expected: ones digit reset to 0
        // ------------------------------------------------------------
        // Write year=0x00A0, month=0x01, day=0x01
        wb_write({16'h00A0, 8'h01, 8'h01});
        // Read back and check
        wb_read(read_data);
        ones = get_year_ones(read_data);
        if (ones != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: expected ones=0, got %d", ones);
        end

        // ------------------------------------------------------------
        // Test 2: year_tens_invalid
        // Write a year with tens digit > 9 (e.g., 0x0B0 = 11)
        // Expected: tens digit reset to 0
        // ------------------------------------------------------------
        wb_write({16'h0B00, 8'h01, 8'h01});
        wb_read(read_data);
        tens = get_year_tens(read_data);
        if (tens != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got %d", tens);
        end

        // ------------------------------------------------------------
        // Test 3: year_hundreds_invalid
        // Write a year with hundreds digit > 9 (e.g., 0xC00 = 12)
        // Expected: hundreds digit reset to 0
        // ------------------------------------------------------------
        wb_write({16'hC000, 8'h01, 8'h01});
        wb_read(read_data);
        hundreds = get_year_hundreds(read_data);
        if (hundreds != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: expected hundreds=0, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Additional check: multiple invalid digits simultaneously
        // Write year with all three digits invalid (0xFED)
        // Expected: all invalid digits reset to 0
        // ------------------------------------------------------------
        wb_write({16'hFED0, 8'h01, 8'h01});
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: expected ones=0, got %d", ones);
        end
        if (tens != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: expected tens=0, got %d", tens);
        end
        if (hundreds != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: expected hundreds=0, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Additional check: valid BCD digits should remain unchanged
        // Write year=0x123 (all valid BCD)
        // Expected: no reset
        // ------------------------------------------------------------
        wb_write({16'h1230, 8'h01, 8'h01});
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_ones: expected ones=3, got %d", ones);
        end
        if (tens != 4'd2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_tens: expected tens=2, got %d", tens);
        end
        if (hundreds != 4'd1) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_hundreds: expected hundreds=1, got %d", hundreds);
        end

        // ------------------------------------------------------------
        // Additional check: validation happens every clock cycle
        // Write valid year, then write invalid year, check immediately
        // ------------------------------------------------------------
        wb_write({16'h9990, 8'h01, 8'h01});  // all valid 9's
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd9 || tens != 4'd9 || hundreds != 4'd9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] pre_invalid_check: expected all 9s");
        end

        // Now write invalid year
        wb_write({16'hABC0, 8'h01, 8'h01});  // A=10, B=11, C=12 -> all invalid
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_ones: expected ones=0, got %d", ones);
        end
        if (tens != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_tens: expected tens=0, got %d", tens);
        end
        if (hundreds != 4'd0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_hundreds: expected hundreds=0, got %d", hundreds);
        end

        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

endmodule
