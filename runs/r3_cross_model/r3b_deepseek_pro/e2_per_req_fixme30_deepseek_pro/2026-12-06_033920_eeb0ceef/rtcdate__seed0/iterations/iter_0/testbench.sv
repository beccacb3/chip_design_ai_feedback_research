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
    task automatic wb_write(input [31:0] data);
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
    task automatic wb_read(output [31:0] data);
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
    // year is 16 bits: [31:16]
    // BCD digits: hundreds (bits 15:12), tens (bits 11:8), ones (bits 7:4), thousands (bits 3:0) - but spec says ones, tens, hundreds
    // According to spec: year_ones, year_tens, year_hundreds
    // Assuming year is stored as 4 BCD digits in 16 bits: [15:12] hundreds, [11:8] tens, [7:4] ones, [3:0] thousands? 
    // Let's check typical RTC: year is often 2-digit BCD (00-99) in low byte, or 4-digit BCD.
    // Spec says: "If any BCD digit (ones, tens, or hundreds) is greater than 9, that digit is reset to 0."
    // This implies year has at least 3 BCD digits: ones, tens, hundreds.
    // So year is 12 bits? Or 16 bits with thousands digit?
    // Let's assume year is 16 bits: [15:12] thousands, [11:8] hundreds, [7:4] tens, [3:0] ones.
    // But spec only mentions ones, tens, hundreds. So we test those three digits.
    // We'll write values that violate BCD for each digit and check they become 0.

    function automatic logic [3:0] get_year_ones(logic [31:0] data);
        return data[19:16]; // Assuming year is [31:16], ones are [19:16]
    endfunction

    function automatic logic [3:0] get_year_tens(logic [31:0] data);
        return data[23:20]; // tens [23:20]
    endfunction

    function automatic logic [3:0] get_year_hundreds(logic [31:0] data);
        return data[27:24]; // hundreds [27:24]
    endfunction

    // Test procedure
    initial begin
        logic [31:0] read_data;
        logic [31:0] write_val;

        // Initialize
        i_clk = 0;
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait a few cycles for reset/initialization
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: year_ones_invalid
        // Write a year with ones digit > 9 (e.g., 0xA)
        // Expected: ones digit becomes 0, other digits unchanged
        // ------------------------------------------------------------
        // Set a known good date first: year = 0x1234 (ones=4, tens=3, hundreds=2, thousands=1)
        // But we only care about year BCD validation.
        // Write year with invalid ones: 0x123A (ones=0xA)
        write_val = 32'h123A_0000; // year=0x123A, month=00, day=00
        wb_write(write_val);
        // Read back
        wb_read(read_data);
        // Check ones digit is 0
        if (get_year_ones(read_data) != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: expected ones=0, got %h", get_year_ones(read_data));
        end
        // Check other digits unchanged
        if (get_year_tens(read_data) != 4'h3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: tens changed to %h", get_year_tens(read_data));
        end
        if (get_year_hundreds(read_data) != 4'h2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: hundreds changed to %h", get_year_hundreds(read_data));
        end

        // ------------------------------------------------------------
        // Test 2: year_tens_invalid
        // Write a year with tens digit > 9 (e.g., 0xB)
        // Expected: tens digit becomes 0
        // ------------------------------------------------------------
        write_val = 32'h12B4_0000; // tens=0xB
        wb_write(write_val);
        wb_read(read_data);
        if (get_year_tens(read_data) != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got %h", get_year_tens(read_data));
        end
        if (get_year_ones(read_data) != 4'h4) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: ones changed to %h", get_year_ones(read_data));
        end
        if (get_year_hundreds(read_data) != 4'h2) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: hundreds changed to %h", get_year_hundreds(read_data));
        end

        // ------------------------------------------------------------
        // Test 3: year_hundreds_invalid
        // Write a year with hundreds digit > 9 (e.g., 0xC)
        // Expected: hundreds digit becomes 0
        // ------------------------------------------------------------
        write_val = 32'h1C34_0000; // hundreds=0xC
        wb_write(write_val);
        wb_read(read_data);
        if (get_year_hundreds(read_data) != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: expected hundreds=0, got %h", get_year_hundreds(read_data));
        end
        if (get_year_ones(read_data) != 4'h4) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: ones changed to %h", get_year_ones(read_data));
        end
        if (get_year_tens(read_data) != 4'h3) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: tens changed to %h", get_year_tens(read_data));
        end

        // ------------------------------------------------------------
        // Additional check: multiple invalid digits simultaneously
        // Write year with ones=0xA, tens=0xB, hundreds=0xC
        // Expected: all three become 0
        // ------------------------------------------------------------
        write_val = 32'h1CBA_0000;
        wb_write(write_val);
        wb_read(read_data);
        if (get_year_ones(read_data) != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: ones not zero, got %h", get_year_ones(read_data));
        end
        if (get_year_tens(read_data) != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: tens not zero, got %h", get_year_tens(read_data));
        end
        if (get_year_hundreds(read_data) != 4'h0) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: hundreds not zero, got %h", get_year_hundreds(read_data));
        end

        // ------------------------------------------------------------
        // Check that valid BCD digits are preserved
        // Write year with all valid BCD digits: 0x1999
        // ------------------------------------------------------------
        write_val = 32'h1999_0000;
        wb_write(write_val);
        wb_read(read_data);
        if (get_year_ones(read_data) != 4'h9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_bcd: ones changed to %h", get_year_ones(read_data));
        end
        if (get_year_tens(read_data) != 4'h9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_bcd: tens changed to %h", get_year_tens(read_data));
        end
        if (get_year_hundreds(read_data) != 4'h9) begin
            $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_bcd: hundreds changed to %h", get_year_hundreds(read_data));
        end

        // ------------------------------------------------------------
        // Check that validation happens on every clock cycle, not just writes.
        // Write invalid year, then toggle clock without any bus activity.
        // The invalid digits should already be corrected after the write,
        // but we verify they stay corrected over multiple cycles.
        // ------------------------------------------------------------
        write_val = 32'h1ABC_0000; // ones=0xC, tens=0xB, hundreds=0xA
        wb_write(write_val);
        // Read immediately
        wb_read(read_data);
        if (get_year_ones(read_data) != 4'h0) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] persist1: ones not zero");
        if (get_year_tens(read_data) != 4'h0) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] persist1: tens not zero");
        if (get_year_hundreds(read_data) != 4'h0) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] persist1: hundreds not zero");
        // Wait several cycles
        repeat(10) @(posedge i_clk);
        wb_read(read_data);
        if (get_year_ones(read_data) != 4'h0) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] persist2: ones not zero after cycles");
        if (get_year_tens(read_data) != 4'h0) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] persist2: tens not zero after cycles");
        if (get_year_hundreds(read_data) != 4'h0) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] persist2: hundreds not zero after cycles");

        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

endmodule
