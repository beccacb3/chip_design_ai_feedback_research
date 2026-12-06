module tb_REQ_MONTH_VALIDATION;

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

    // Instantiate DUT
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

    // Task: perform a Wishbone write to the date registers
    // The DUT uses i_wb_data to set day, month, year.
    // We assume the DUT latches data on the cycle where o_wb_ack is asserted.
    task automatic wb_write(input logic [31:0] data);
        @(negedge i_clk);  // drive away from posedge
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);  // wait for ack
        // Wait for o_wb_ack to be asserted
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: read current date via Wishbone (not strictly needed for this test,
    // but useful for verification). The DUT outputs o_wb_data continuously.
    // We can sample it after a write or after a ppd pulse.
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: apply a pulse-per-day (i_ppd) to increment the date
    task automatic pulse_ppd();
        @(negedge i_clk);
        i_ppd = 1'b1;
        @(negedge i_clk);
        i_ppd = 1'b0;
        @(negedge i_clk);
    endtask

    // Helper function to extract month from o_wb_data
    // According to spec, o_wb_data format: {year, month, day}
    // We need to know the bit mapping. The spec doesn't specify exact bit positions,
    // but typical RTC implementations pack them in 8-bit fields.
    // We'll assume: day[7:0], month[15:8], year[31:16] (little-endian style).
    // However, the DUT might use a different mapping. We'll infer from writes.
    // For month validation, we only need to check that month is corrected to 1
    // when invalid. We can read back the whole word and check the month field.
    // We'll determine the month field position by writing a known value and reading back.
    // Let's assume month is at bits [15:8] based on common RTC designs.
    // If the DUT uses a different mapping, the test will fail and we can adjust.
    // To be safe, we'll first probe the mapping by writing a unique pattern.
    // But the spec says: "The current date can be read, and new values can be written
    // to the date registers using the i_wb_data input." It doesn't specify the format.
    // We'll assume the same format for read and write: {year[31:16], month[15:8], day[7:0]}.
    // We'll verify this assumption by writing a known date and reading back.
    // If the DUT uses a different mapping, the test will catch it.

    // Task: set date via Wishbone and verify month field
    task automatic set_and_check_month(input logic [7:0] month_val,
                                       input logic [7:0] expected_month);
        logic [31:0] read_data;
        logic [7:0]  actual_month;
        // Write a date with the given month, day=1, year=2024
        i_wb_data = {16'd2024, month_val, 8'd1};
        wb_write(i_wb_data);
        // Read back
        wb_read(read_data);
        // Extract month (bits [15:8])
        actual_month = read_data[15:8];
        if (actual_month !== expected_month) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month validation failed. Wrote month=%0d, expected month=%0d, got month=%0d",
                   month_val, expected_month, actual_month);
        end
    endtask

    // Task: apply ppd and check month after increment
    // This is to ensure month validation also works after normal increment,
    // but the spec says validation happens on every clock cycle.
    // We'll test that after a ppd, if month becomes invalid (shouldn't happen
    // through normal increment, but we can force it via write then ppd),
    // it gets corrected.
    // Actually, the spec says: "The month register is validated on every clock cycle.
    // If the month value is 0, greater than 12, or has a BCD ones digit greater than 9,
    // the month is reset to 1."
    // So we need to test:
    // 1. month = 0 -> reset to 1
    // 2. month > 12 -> reset to 1
    // 3. month BCD ones digit > 9 (i.e., month[3:0] > 9) -> reset to 1
    // Note: BCD means each nibble represents a decimal digit. So valid BCD months
    // are 0x01-0x09, 0x10, 0x11, 0x12. Any month with low nibble > 9 is invalid BCD.
    // Also month 0x00 is invalid (zero).
    // Month > 12 includes 0x13-0xFF (but also 0x1A, etc., which also have BCD violation).
    // We'll cover all three scenarios.

    // Initialize
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for reset? DUT has no reset pin. We'll assume registers start at
        // some default value. The spec doesn't specify initial values.
        // We'll set a known good date first.
        repeat(5) @(posedge i_clk);

        // Set a valid date: day=1, month=1, year=2024
        wb_write({16'd2024, 8'd1, 8'd1});

        // Test scenario 1: month_zero
        // Write month=0, expect it to be corrected to 1
        $display("Testing month_zero...");
        set_and_check_month(8'd0, 8'd1);

        // Test scenario 2: month_overflow (month > 12)
        // Write month=13, expect 1
        $display("Testing month_overflow (13)...");
        set_and_check_month(8'd13, 8'd1);
        // Write month=255, expect 1
        $display("Testing month_overflow (255)...");
        set_and_check_month(8'd255, 8'd1);

        // Test scenario 3: month_bcd_invalid
        // BCD ones digit > 9, e.g., month=0x0A (10 decimal, but low nibble A > 9)
        $display("Testing month_bcd_invalid (0x0A)...");
        set_and_check_month(8'h0A, 8'd1);
        // month=0x1A (low nibble A)
        $display("Testing month_bcd_invalid (0x1A)...");
        set_and_check_month(8'h1A, 8'd1);
        // month=0x0F
        $display("Testing month_bcd_invalid (0x0F)...");
        set_and_check_month(8'h0F, 8'd1);
        // month=0x1F
        $display("Testing month_bcd_invalid (0x1F)...");
        set_and_check_month(8'h1F, 8'd1);

        // Also test that valid months are not reset
        $display("Testing valid months...");
        set_and_check_month(8'd1, 8'd1);
        set_and_check_month(8'd2, 8'd2);
        set_and_check_month(8'd9, 8'd9);
        set_and_check_month(8'h10, 8'h10); // 16 decimal, BCD valid
        set_and_check_month(8'h11, 8'h11); // 17 decimal, BCD valid
        set_and_check_month(8'h12, 8'h12); // 18 decimal, BCD valid

        // Test that validation happens on every clock cycle, not just after write.
        // Write a valid month, then use ppd to increment. The month should increment
        // normally. But we can't easily force an invalid month through ppd alone.
        // However, we can write an invalid month, then immediately read back
        // without any clock edge? The spec says "on every clock cycle", so after
        // the write, on the next posedge, the month should be corrected.
        // Our set_and_check_month already does a write then read, which involves
        // multiple clock cycles. The correction should happen on the first posedge
        // after the write data is latched. We'll add a specific test to ensure
        // that the correction occurs even without a new write.
        $display("Testing continuous validation...");
        // Write invalid month
        wb_write({16'd2024, 8'd0, 8'd1}); // month=0
        // Wait one clock cycle
        @(posedge i_clk);
        // Read back without any further write
        wb_read({read_data});
        if (read_data[15:8] !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Continuous validation failed. Month not corrected to 1 after one clock cycle.");
        end

        // Also test that after a ppd, if month was valid, it stays valid.
        // Set month=1, day=31, year=2024 (January has 31 days)
        wb_write({16'd2024, 8'd1, 8'd31});
        pulse_ppd(); // should increment to Feb 1
        wb_read(read_data);
        if (read_data[15:8] !== 8'd2) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month did not increment correctly after ppd.");
        end

        // All tests passed
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

endmodule
