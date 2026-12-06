`timescale 1ns / 1ps

module tb_REQ_MONTH_VALIDATION;

    // DUT signals
    reg         i_clk;
    reg         i_ppd;
    reg         i_wb_cyc;
    reg         i_wb_stb;
    reg         i_wb_we;
    reg  [31:0] i_wb_data;
    wire        o_wb_ack;
    wire        o_wb_stall;
    wire [31:0] o_wb_data;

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

    // Check month value via readback
    // expected_month_bcd is the BCD-encoded expected month value (e.g., 8'h12 for December)
    task automatic check_month(input [7:0] expected_month_bcd);
        reg [31:0] read_data;
        wb_read(read_data);
        // Month is in bits [15:8] according to typical RTC layout
        if (read_data[15:8] !== expected_month_bcd) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month mismatch. Expected: 0x%0h, Got: 0x%0h",
                   expected_month_bcd, read_data[15:8]);
        end
    endtask

    // Pulse a day
    task automatic pulse_day();
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
        @(negedge i_clk);
    endtask

    // Initialize DUT to a known state
    // Month values are BCD-encoded: 8'h06 for June, 8'h15 for day 15
    task automatic init_dut();
        // Write a valid date: day=15 (BCD: 0x15), month=6 (BCD: 0x06), year=2024 (0x07E8)
        // Data format: {year[15:0], month[7:0], day[7:0]}
        wb_write({16'd2024, 8'h06, 8'h15});
    endtask

    // Test: month_zero
    task automatic test_month_zero();
        $display("Running test_month_zero...");
        init_dut();
        // Write month=0 (BCD: 0x00) via Wishbone
        wb_write({16'd2024, 8'h00, 8'h15});
        // After write, the DUT should correct month to 1 on next clock edge
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);
        $display("test_month_zero PASSED");
    endtask

    // Test: month_overflow (month > 12)
    task automatic test_month_overflow();
        $display("Running test_month_overflow...");
        init_dut();
        // Write month=13 (BCD: 0x13) via Wishbone
        wb_write({16'd2024, 8'h13, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);
        $display("test_month_overflow PASSED");
    endtask

    // Test: month_bcd_invalid (BCD ones digit > 9)
    // BCD invalid means the lower nibble > 9, e.g., 0x1A (lower nibble A)
    task automatic test_month_bcd_invalid();
        reg [7:0] test_val;
        $display("Running test_month_bcd_invalid...");
        init_dut();

        // Test several BCD-invalid values
        // 0x1A: lower nibble 0xA > 9
        test_val = 8'h1A;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);

        // 0x0F: lower nibble 0xF > 9
        test_val = 8'h0F;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);

        // 0x2B: lower nibble 0xB > 9
        test_val = 8'h2B;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);

        // 0x1D: lower nibble 0xD > 9
        test_val = 8'h1D;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);

        // 0x3E: lower nibble 0xE > 9
        test_val = 8'h3E;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);

        $display("test_month_bcd_invalid PASSED");
    endtask

    // Test: month validation on every clock cycle (continuous correction)
    task automatic test_month_continuous_validation();
        $display("Running test_month_continuous_validation...");
        init_dut();

        // Write invalid month=0 (BCD: 0x00)
        wb_write({16'd2024, 8'h00, 8'h15});
        // Let several clocks pass, month should stay corrected to 1
        repeat(5) @(negedge i_clk);
        check_month(8'h01);

        // Write invalid month=13 (BCD: 0x13)
        wb_write({16'd2024, 8'h13, 8'h15});
        repeat(5) @(negedge i_clk);
        check_month(8'h01);

        // Write BCD invalid month=0x1A
        wb_write({16'd2024, 8'h1A, 8'h15});
        repeat(5) @(negedge i_clk);
        check_month(8'h01);

        // Verify that a valid month (e.g., 12, BCD: 0x12) is NOT corrected
        wb_write({16'd2024, 8'h12, 8'h15});
        repeat(5) @(negedge i_clk);
        check_month(8'h12);

        // Verify that another valid month (e.g., 10, BCD: 0x10) is NOT corrected
        wb_write({16'd2024, 8'h10, 8'h15});
        repeat(5) @(negedge i_clk);
        check_month(8'h10);

        $display("test_month_continuous_validation PASSED");
    endtask

    // Test: month validation after day pulse
    task automatic test_month_validation_after_ppd();
        $display("Running test_month_validation_after_ppd...");
        init_dut();

        // Set to end of January to roll to February
        // January = 1 (BCD: 0x01), day 31 (BCD: 0x31)
        wb_write({16'd2024, 8'h01, 8'h31});
        @(negedge i_clk);
        @(negedge i_clk);
        pulse_day();
        // Should now be Feb 1 (month BCD: 0x02)
        check_month(8'h02);

        // Now corrupt month to 0 via write, then pulse day
        wb_write({16'd2024, 8'h00, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        // Month should be corrected to 1 before pulse
        check_month(8'h01);
        pulse_day();
        // After pulse, month should still be valid (day increments)
        check_month(8'h01);

        $display("test_month_validation_after_ppd PASSED");
    endtask

    // Test: month validation with BCD upper nibble invalid but lower valid
    // e.g., 0xF2 has lower nibble 2 (valid) but upper nibble F (invalid for BCD tens)
    // The spec only checks "BCD ones digit greater than 9", so 0xF2 should be caught
    // because the ones digit (lower nibble) is 2 which is <= 9, but the value may
    // still be > 12 or the upper nibble may cause issues. We test boundary cases.
    task automatic test_month_bcd_edge_cases();
        reg [7:0] test_val;
        $display("Running test_month_bcd_edge_cases...");
        init_dut();

        // 0x0A: lower nibble A > 9, should reset to 1
        test_val = 8'h0A;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);

        // 0x09: lower nibble 9 <= 9, value 9 <= 12, should be valid
        test_val = 8'h09;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h09);

        // 0x10: lower nibble 0 <= 9, value 10 <= 12, should be valid (BCD for 10)
        test_val = 8'h10;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h10);

        // 0x1C: lower nibble C > 9, should reset to 1
        test_val = 8'h1C;
        wb_write({16'd2024, test_val, 8'h15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'h01);

        $display("test_month_bcd_edge_cases PASSED");
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'd0;

        // Wait for reset-like stabilization
        repeat(10) @(negedge i_clk);

        // Run all tests
        test_month_zero();
        test_month_overflow();
        test_month_bcd_invalid();
        test_month_continuous_validation();
        test_month_validation_after_ppd();
        test_month_bcd_edge_cases();

        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

endmodule
