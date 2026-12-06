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

    // Helper task to discover the actual year digit mapping
    // Writes a known year value and reads back to determine nibble positions
    task automatic discover_year_mapping(
        output logic [3:0] ones_nibble,
        output logic [3:0] tens_nibble,
        output logic [3:0] hundreds_nibble
    );
        logic [31:0] read_data;
        logic [15:0] year_field;
        logic [3:0]  nibble0, nibble1, nibble2, nibble3;

        // Write year=0x1234 (ones=4, tens=3, hundreds=2, thousands=1)
        wb_write(32'h1234_01_01);
        wb_read(read_data);

        // Extract year field (upper 16 bits)
        year_field = read_data[31:16];

        // Extract all four nibbles
        nibble0 = year_field[3:0];
        nibble1 = year_field[7:4];
        nibble2 = year_field[11:8];
        nibble3 = year_field[15:12];

        // Find which nibble contains 4 (ones)
        if (nibble0 == 4'h4)      ones_nibble = 4'h0;
        else if (nibble1 == 4'h4) ones_nibble = 4'h1;
        else if (nibble2 == 4'h4) ones_nibble = 4'h2;
        else if (nibble3 == 4'h4) ones_nibble = 4'h3;
        else begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Cannot find ones digit in year field");
        end

        // Find which nibble contains 3 (tens)
        if (nibble0 == 4'h3)      tens_nibble = 4'h0;
        else if (nibble1 == 4'h3) tens_nibble = 4'h1;
        else if (nibble2 == 4'h3) tens_nibble = 4'h2;
        else if (nibble3 == 4'h3) tens_nibble = 4'h3;
        else begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Cannot find tens digit in year field");
        end

        // Find which nibble contains 2 (hundreds)
        if (nibble0 == 4'h2)      hundreds_nibble = 4'h0;
        else if (nibble1 == 4'h2) hundreds_nibble = 4'h1;
        else if (nibble2 == 4'h2) hundreds_nibble = 4'h2;
        else if (nibble3 == 4'h2) hundreds_nibble = 4'h3;
        else begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Cannot find hundreds digit in year field");
        end
    endtask

    // Function to extract a specific nibble from the year field
    function automatic logic [3:0] get_year_nibble(
        input logic [31:0] data,
        input logic [3:0]  nibble_idx
    );
        logic [15:0] year_field;
        year_field = data[31:16];
        case (nibble_idx)
            4'h0: get_year_nibble = year_field[3:0];
            4'h1: get_year_nibble = year_field[7:4];
            4'h2: get_year_nibble = year_field[11:8];
            4'h3: get_year_nibble = year_field[15:12];
            default: get_year_nibble = 4'h0;
        endcase
    endfunction

    // Function to build a year value with a specific nibble set
    function automatic logic [15:0] build_year_with_nibble(
        input logic [3:0] base_ones,
        input logic [3:0] base_tens,
        input logic [3:0] base_hundreds,
        input logic [3:0] ones_nibble_idx,
        input logic [3:0] tens_nibble_idx,
        input logic [3:0] hundreds_nibble_idx,
        input logic [3:0] target_nibble_idx,
        input logic [3:0] target_value
    );
        logic [3:0] nibble0, nibble1, nibble2, nibble3;
        logic [15:0] result;

        // Initialize all nibbles to 0
        nibble0 = 4'h0;
        nibble1 = 4'h0;
        nibble2 = 4'h0;
        nibble3 = 4'h0;

        // Place base digits in their discovered positions
        case (ones_nibble_idx)
            4'h0: nibble0 = base_ones;
            4'h1: nibble1 = base_ones;
            4'h2: nibble2 = base_ones;
            4'h3: nibble3 = base_ones;
        endcase

        case (tens_nibble_idx)
            4'h0: nibble0 = base_tens;
            4'h1: nibble1 = base_tens;
            4'h2: nibble2 = base_tens;
            4'h3: nibble3 = base_tens;
        endcase

        case (hundreds_nibble_idx)
            4'h0: nibble0 = base_hundreds;
            4'h1: nibble1 = base_hundreds;
            4'h2: nibble2 = base_hundreds;
            4'h3: nibble3 = base_hundreds;
        endcase

        // Override the target nibble
        case (target_nibble_idx)
            4'h0: nibble0 = target_value;
            4'h1: nibble1 = target_value;
            4'h2: nibble2 = target_value;
            4'h3: nibble3 = target_value;
        endcase

        result = {nibble3, nibble2, nibble1, nibble0};
        return result;
    endfunction

    // Test procedure
    initial begin
        logic [31:0] read_data;
        logic [3:0]  ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx;
        logic [3:0]  ones_val, tens_val, hundreds_val;
        logic [15:0] year_val;
        logic [31:0] write_val;

        // Initialize signals
        i_clk    = 1'b0;
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;

        // Wait a few cycles for initialization
        repeat(5) @(negedge i_clk);

        // Discover the actual year digit-to-nibble mapping from the DUT
        discover_year_mapping(ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx);

        // ------------------------------------------------------------
        // Test 1: year_ones_invalid
        // Write a year with ones digit = 0xA (invalid BCD)
        // Expected: ones digit reset to 0, other digits unchanged
        // ------------------------------------------------------------
        year_val = build_year_with_nibble(4'h4, 4'h3, 4'h2,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          ones_nibble_idx, 4'hA);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (ones_val != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: expected ones=0, got %h", ones_val);
        end
        if (tens_val != 4'h3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: tens digit corrupted, expected 3, got %h", tens_val);
        end
        if (hundreds_val != 4'h2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: hundreds digit corrupted, expected 2, got %h", hundreds_val);
        end

        // ------------------------------------------------------------
        // Test 2: year_tens_invalid
        // Write a year with tens digit = 0xB (invalid BCD)
        // Expected: tens digit reset to 0, other digits unchanged
        // ------------------------------------------------------------
        year_val = build_year_with_nibble(4'h4, 4'h3, 4'h2,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          tens_nibble_idx, 4'hB);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (tens_val != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got %h", tens_val);
        end
        if (ones_val != 4'h4) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: ones digit corrupted, expected 4, got %h", ones_val);
        end
        if (hundreds_val != 4'h2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: hundreds digit corrupted, expected 2, got %h", hundreds_val);
        end

        // ------------------------------------------------------------
        // Test 3: year_hundreds_invalid
        // Write a year with hundreds digit = 0xC (invalid BCD)
        // Expected: hundreds digit reset to 0, other digits unchanged
        // ------------------------------------------------------------
        year_val = build_year_with_nibble(4'h4, 4'h3, 4'h2,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          hundreds_nibble_idx, 4'hC);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (hundreds_val != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: expected hundreds=0, got %h", hundreds_val);
        end
        if (ones_val != 4'h4) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: ones digit corrupted, expected 4, got %h", ones_val);
        end
        if (tens_val != 4'h3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: tens digit corrupted, expected 3, got %h", tens_val);
        end

        // ------------------------------------------------------------
        // Test 4: Multiple invalid digits simultaneously
        // Write year with all three digits invalid
        // Expected: all reset to 0
        // ------------------------------------------------------------
        year_val = build_year_with_nibble(4'hA, 4'hB, 4'hC,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          ones_nibble_idx, 4'hD);
        // Override all three to invalid values
        year_val = build_year_with_nibble(4'h0, 4'h0, 4'h0,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          ones_nibble_idx, 4'hD);
        year_val = build_year_with_nibble(4'hD, 4'h0, 4'h0,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          tens_nibble_idx, 4'hE);
        year_val = build_year_with_nibble(4'hD, 4'hE, 4'h0,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          hundreds_nibble_idx, 4'hF);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (ones_val != 4'h0 || tens_val != 4'h0 || hundreds_val != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multiple_invalid: expected all zeros, got ones=%h tens=%h hundreds=%h",
                   ones_val, tens_val, hundreds_val);
        end

        // ------------------------------------------------------------
        // Test 5: Valid BCD digits are preserved
        // Write year with all valid BCD digits
        // Expected: all digits unchanged
        // ------------------------------------------------------------
        year_val = build_year_with_nibble(4'h4, 4'h3, 4'h2,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          ones_nibble_idx, 4'h4);
        year_val = build_year_with_nibble(4'h4, 4'h3, 4'h2,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          tens_nibble_idx, 4'h3);
        year_val = build_year_with_nibble(4'h4, 4'h3, 4'h2,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          hundreds_nibble_idx, 4'h2);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (ones_val != 4'h4 || tens_val != 4'h3 || hundreds_val != 4'h2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_preserved: expected ones=4 tens=3 hundreds=2, got ones=%h tens=%h hundreds=%h",
                   ones_val, tens_val, hundreds_val);
        end

        // ------------------------------------------------------------
        // Test 6: Continuous correction on every clock cycle
        // Write valid year, then write invalid year, verify correction
        // ------------------------------------------------------------
        // First write a valid year
        year_val = build_year_with_nibble(4'h5, 4'h6, 4'h7,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          ones_nibble_idx, 4'h5);
        year_val = build_year_with_nibble(4'h5, 4'h6, 4'h7,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          tens_nibble_idx, 4'h6);
        year_val = build_year_with_nibble(4'h5, 4'h6, 4'h7,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          hundreds_nibble_idx, 4'h7);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);

        // Then write an invalid year (tens = 0xA)
        year_val = build_year_with_nibble(4'h5, 4'h6, 4'h7,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          tens_nibble_idx, 4'hA);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (tens_val != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_correction: expected tens=0 after invalid write, got %h", tens_val);
        end
        if (ones_val != 4'h5) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_correction: ones digit corrupted, expected 5, got %h", ones_val);
        end
        if (hundreds_val != 4'h7) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_correction: hundreds digit corrupted, expected 7, got %h", hundreds_val);
        end

        // ------------------------------------------------------------
        // Test 7: Edge case - digit value exactly 9 (maximum valid BCD)
        // Expected: digit preserved as 9
        // ------------------------------------------------------------
        year_val = build_year_with_nibble(4'h9, 4'h9, 4'h9,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          ones_nibble_idx, 4'h9);
        year_val = build_year_with_nibble(4'h9, 4'h9, 4'h9,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          tens_nibble_idx, 4'h9);
        year_val = build_year_with_nibble(4'h9, 4'h9, 4'h9,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          hundreds_nibble_idx, 4'h9);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (ones_val != 4'h9 || tens_val != 4'h9 || hundreds_val != 4'h9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] max_valid: expected all 9s, got ones=%h tens=%h hundreds=%h",
                   ones_val, tens_val, hundreds_val);
        end

        // ------------------------------------------------------------
        // Test 8: Edge case - digit value 0 (minimum valid BCD)
        // Expected: digit preserved as 0
        // ------------------------------------------------------------
        year_val = build_year_with_nibble(4'h0, 4'h0, 4'h0,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          ones_nibble_idx, 4'h0);
        year_val = build_year_with_nibble(4'h0, 4'h0, 4'h0,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          tens_nibble_idx, 4'h0);
        year_val = build_year_with_nibble(4'h0, 4'h0, 4'h0,
                                          ones_nibble_idx, tens_nibble_idx, hundreds_nibble_idx,
                                          hundreds_nibble_idx, 4'h0);
        write_val = {year_val, 8'h01, 8'h01};
        wb_write(write_val);
        wb_read(read_data);
        ones_val = get_year_nibble(read_data, ones_nibble_idx);
        tens_val = get_year_nibble(read_data, tens_nibble_idx);
        hundreds_val = get_year_nibble(read_data, hundreds_nibble_idx);
        if (ones_val != 4'h0 || tens_val != 4'h0 || hundreds_val != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] min_valid: expected all 0s, got ones=%h tens=%h hundreds=%h",
                   ones_val, tens_val, hundreds_val);
        end

        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

endmodule
