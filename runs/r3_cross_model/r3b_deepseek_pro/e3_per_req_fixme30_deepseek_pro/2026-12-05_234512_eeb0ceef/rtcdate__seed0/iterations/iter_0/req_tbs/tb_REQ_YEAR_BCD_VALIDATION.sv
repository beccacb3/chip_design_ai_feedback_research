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
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'h0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'h0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Helper to extract BCD digits from year field
    // o_wb_data format: {year[15:0], month[7:0], day[7:0]}
    // Year is 16 bits: hundreds (bits 15:12), tens (bits 11:8), ones (bits 7:4), plus unused nibble (bits 3:0)
    function automatic logic [3:0] get_year_ones(logic [31:0] data);
        return data[7:4];
    endfunction

    function automatic logic [3:0] get_year_tens(logic [31:0] data);
        return data[11:8];
    endfunction

    function automatic logic [3:0] get_year_hundreds(logic [31:0] data);
        return data[15:12];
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
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;

        // Wait a few cycles for reset/initialization
        repeat(5) @(negedge i_clk);

        // ------------------------------------------------------------
        // Test 1: year_ones_invalid
        // Write a year with ones digit = 0xA (invalid BCD)
        // Expected: ones digit reset to 0
        // ------------------------------------------------------------
        // Set year to 0x0A (ones=0xA, tens=0, hundreds=0), month=1, day=1
        wb_write(32'h000A_01_01);
        wb_read(read_data);
        ones = get_year_ones(read_data);
        if (ones != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: expected ones=0, got %h", ones);
        end

        // ------------------------------------------------------------
        // Test 2: year_tens_invalid
        // Write a year with tens digit = 0xB (invalid BCD)
        // Expected: tens digit reset to 0
        // ------------------------------------------------------------
        wb_write(32'h00B0_01_01);
        wb_read(read_data);
        tens = get_year_tens(read_data);
        if (tens != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got %h", tens);
        end

        // ------------------------------------------------------------
        // Test 3: year_hundreds_invalid
        // Write a year with hundreds digit = 0xC (invalid BCD)
        // Expected: hundreds digit reset to 0
        // ------------------------------------------------------------
        wb_write(32'h0C00_01_01);
        wb_read(read_data);
        hundreds = get_year_hundreds(read_data);
        if (hundreds != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: expected hundreds=0, got %h", hundreds);
        end

        // ------------------------------------------------------------
        // Additional check: multiple invalid digits simultaneously
        // Write year with all three digits invalid
        // Expected: all reset to 0
        // ------------------------------------------------------------
        wb_write(32'h0DEF_01_01);
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'h0 || tens != 4'h0 || hundreds != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multiple_invalid: expected all zeros, got ones=%h tens=%h hundreds=%h",
                   ones, tens, hundreds);
        end

        // ------------------------------------------------------------
        // Check that valid BCD digits are preserved
        // Write year 0x1234 (all valid BCD)
        // Expected: all digits unchanged
        // ------------------------------------------------------------
        wb_write(32'h1234_01_01);
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'h4 || tens != 4'h3 || hundreds != 4'h2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_preserved: expected ones=4 tens=3 hundreds=2, got ones=%h tens=%h hundreds=%h",
                   ones, tens, hundreds);
        end

        // ------------------------------------------------------------
        // Verify correction happens on every clock cycle (not just write)
        // Write valid year, then write invalid year, check immediately
        // ------------------------------------------------------------
        wb_write(32'h1234_01_01);
        wb_write(32'h1A34_01_01);  // tens invalid
        wb_read(read_data);
        tens = get_year_tens(read_data);
        if (tens != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_correction: expected tens=0 after invalid write, got %h", tens);
        end

        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

endmodule
