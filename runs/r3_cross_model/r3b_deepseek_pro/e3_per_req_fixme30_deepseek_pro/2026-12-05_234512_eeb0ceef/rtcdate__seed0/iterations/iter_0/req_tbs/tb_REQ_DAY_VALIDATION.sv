module tb_REQ_DAY_VALIDATION;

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

    // Wishbone write task
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        @(negedge i_clk);
    endtask

    // Helper to extract day from o_wb_data
    // According to spec, o_wb_data format: {year, month, day}
    // Assuming day is in bits [7:0], month [15:8], year [31:16]
    function automatic logic [7:0] get_day(logic [31:0] wb_data);
        return wb_data[7:0];
    endfunction

    // Check day value via Wishbone read
    task automatic check_day(input logic [7:0] expected, input string reason);
        logic [31:0] rd_data;
        wb_read(rd_data);
        if (get_day(rd_data) !== expected) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s - Expected day=%0d, got %0d",
                   reason, expected, get_day(rd_data));
        end
    endtask

    // Initialize DUT to a known state
    task automatic init_dut();
        // Write a valid date: day=15, month=6, year=2024
        // Format: year[31:16], month[15:8], day[7:0]
        wb_write({16'd2024, 8'd6, 8'd15});
        // Verify initial state
        check_day(8'd15, "Initial state check");
    endtask

    // Test: day_zero
    task automatic test_day_zero();
        // Write day=0 via Wishbone
        wb_write({16'd2024, 8'd6, 8'd0});
        // After write, the DUT should correct day=0 to day=1
        check_day(8'd1, "day_zero: day=0 should be corrected to 1");
    endtask

    // Test: day_overflow (day > 31)
    task automatic test_day_overflow();
        // Write day=32 via Wishbone
        wb_write({16'd2024, 8'd6, 8'd32});
        // After write, the DUT should correct day=32 to day=1
        check_day(8'd1, "day_overflow: day=32 should be corrected to 1");

        // Also test day=255 (max 8-bit)
        wb_write({16'd2024, 8'd6, 8'd255});
        check_day(8'd1, "day_overflow: day=255 should be corrected to 1");
    endtask

    // Test: day_bcd_invalid (BCD ones digit > 9)
    // BCD ones digit > 9 means the lower nibble (bits [3:0]) > 4'b1001 (9)
    task automatic test_day_bcd_invalid();
        // Write day with ones digit = 0xA (10 decimal, invalid BCD)
        // 8'h1A: tens=1, ones=0xA (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h1A});
        check_day(8'd1, "day_bcd_invalid: day=0x1A (ones=0xA) should be corrected to 1");

        // Write day with ones digit = 0xF (15 decimal, invalid BCD)
        // 8'h2F: tens=2, ones=0xF (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h2F});
        check_day(8'd1, "day_bcd_invalid: day=0x2F (ones=0xF) should be corrected to 1");

        // Write day with ones digit = 0x9 (valid BCD) - should NOT be corrected
        // 8'h19: tens=1, ones=9 (valid BCD, value 19)
        wb_write({16'd2024, 8'd6, 8'h19});
        check_day(8'h19, "day_bcd_invalid: day=0x19 (valid BCD) should remain unchanged");

        // Write day with ones digit = 0x0 (valid BCD) - should NOT be corrected
        // 8'h10: tens=1, ones=0 (valid BCD, value 10)
        wb_write({16'd2024, 8'd6, 8'h10});
        check_day(8'h10, "day_bcd_invalid: day=0x10 (valid BCD) should remain unchanged");
    endtask

    // Test: day validation happens on every clock cycle (not just writes)
    task automatic test_continuous_validation();
        logic [31:0] rd_data;

        // Write a valid day first
        wb_write({16'd2024, 8'd6, 8'd15});
        check_day(8'd15, "Continuous validation: initial valid day");

        // Now write an invalid day (0)
        wb_write({16'd2024, 8'd6, 8'd0});
        check_day(8'd1, "Continuous validation: day=0 corrected to 1");

        // Wait a few clock cycles and verify it stays corrected
        repeat(5) @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Continuous validation: day should remain 1 after correction");
        end

        // Write another invalid day (BCD invalid)
        wb_write({16'd2024, 8'd6, 8'h3A});
        check_day(8'd1, "Continuous validation: day=0x3A corrected to 1");

        // Wait a few clock cycles and verify
        repeat(5) @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== 8'd1) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Continuous validation: day should remain 1 after BCD correction");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'd0;

        // Wait for reset/initialization
        repeat(10) @(posedge i_clk);

        // Initialize DUT to known state
        init_dut();

        // Run all tests
        $display("Running test: day_zero");
        test_day_zero();

        $display("Running test: day_overflow");
        test_day_overflow();

        $display("Running test: day_bcd_invalid");
        test_day_bcd_invalid();

        $display("Running test: continuous_validation");
        test_continuous_validation();

        // All tests passed
        $display("PASS: [REQ_DAY_VALIDATION]");
        $finish;
    end

endmodule
