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

    // Extract day from o_wb_data (bits [7:0])
    function automatic logic [7:0] get_day(logic [31:0] wb_data);
        return wb_data[7:0];
    endfunction

    // Check day value via Wishbone read
    task automatic check_day(input logic [7:0] expected, input string reason);
        logic [31:0] rd_data;
        wb_read(rd_data);
        if (get_day(rd_data) !== expected) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s - Expected day=0x%0h, got 0x%0h",
                   reason, expected, get_day(rd_data));
        end
    endtask

    // Initialize DUT to a known state with a valid day
    task automatic init_dut();
        // Write a valid date: day=0x15 (BCD 15), month=6, year=2024
        // Format: year[31:16], month[15:8], day[7:0]
        wb_write({16'd2024, 8'd6, 8'h15});
        // Verify initial state
        check_day(8'h15, "Initial state check");
    endtask

    // Test: day_zero
    task automatic test_day_zero();
        // Write day=0x00 via Wishbone (day value is 0)
        wb_write({16'd2024, 8'd6, 8'h00});
        // After write, the DUT should correct day=0 to day=1 (0x01)
        check_day(8'h01, "day_zero: day=0x00 should be corrected to 0x01");
    endtask

    // Test: day_overflow (day > 31)
    task automatic test_day_overflow();
        // Write day=0x32 (BCD 32, >31) via Wishbone
        wb_write({16'd2024, 8'd6, 8'h32});
        // After write, the DUT should correct day=32 to day=1 (0x01)
        check_day(8'h01, "day_overflow: day=0x32 should be corrected to 0x01");

        // Write day=0x99 (BCD 99, >31) via Wishbone
        wb_write({16'd2024, 8'd6, 8'h99});
        // After write, the DUT should correct day=99 to day=1 (0x01)
        check_day(8'h01, "day_overflow: day=0x99 should be corrected to 0x01");

        // Write day=0x40 (BCD 40, >31) via Wishbone
        wb_write({16'd2024, 8'd6, 8'h40});
        // After write, the DUT should correct day=40 to day=1 (0x01)
        check_day(8'h01, "day_overflow: day=0x40 should be corrected to 0x01");
    endtask

    // Test: day_bcd_invalid (BCD ones digit > 9)
    task automatic test_day_bcd_invalid();
        // Write day with ones digit = 0xA (invalid BCD)
        // 0x1A: tens=1, ones=0xA (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h1A});
        check_day(8'h01, "day_bcd_invalid: day=0x1A (ones=0xA) should be corrected to 0x01");

        // Write day with ones digit = 0xF (invalid BCD)
        // 0x2F: tens=2, ones=0xF (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h2F});
        check_day(8'h01, "day_bcd_invalid: day=0x2F (ones=0xF) should be corrected to 0x01");

        // Write day with ones digit = 0xB (invalid BCD)
        // 0x0B: tens=0, ones=0xB (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h0B});
        check_day(8'h01, "day_bcd_invalid: day=0x0B (ones=0xB) should be corrected to 0x01");

        // Write day with ones digit = 0xC (invalid BCD)
        // 0x3C: tens=3, ones=0xC (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h3C});
        check_day(8'h01, "day_bcd_invalid: day=0x3C (ones=0xC) should be corrected to 0x01");

        // Write day with ones digit = 0xD (invalid BCD)
        // 0x1D: tens=1, ones=0xD (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h1D});
        check_day(8'h01, "day_bcd_invalid: day=0x1D (ones=0xD) should be corrected to 0x01");

        // Write day with ones digit = 0xE (invalid BCD)
        // 0x2E: tens=2, ones=0xE (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h2E});
        check_day(8'h01, "day_bcd_invalid: day=0x2E (ones=0xE) should be corrected to 0x01");

        // Write day with valid BCD ones digit (0x9) - should NOT be corrected
        // 0x19: tens=1, ones=9 (valid BCD, value 19, <=31)
        wb_write({16'd2024, 8'd6, 8'h19});
        check_day(8'h19, "day_bcd_invalid: day=0x19 (valid BCD) should remain unchanged");

        // Write day with valid BCD ones digit (0x0) - should NOT be corrected
        // 0x10: tens=1, ones=0 (valid BCD, value 10, <=31)
        wb_write({16'd2024, 8'd6, 8'h10});
        check_day(8'h10, "day_bcd_invalid: day=0x10 (valid BCD) should remain unchanged");

        // Write day with valid BCD ones digit (0x5) - should NOT be corrected
        // 0x25: tens=2, ones=5 (valid BCD, value 25, <=31)
        wb_write({16'd2024, 8'd6, 8'h25});
        check_day(8'h25, "day_bcd_invalid: day=0x25 (valid BCD) should remain unchanged");
    endtask

    // Test: day validation happens on every clock cycle (not just writes)
    task automatic test_continuous_validation();
        logic [31:0] rd_data;

        // Write a valid day first
        wb_write({16'd2024, 8'd6, 8'h15});
        check_day(8'h15, "Continuous validation: initial valid day");

        // Now write an invalid day (0x00)
        wb_write({16'd2024, 8'd6, 8'h00});
        check_day(8'h01, "Continuous validation: day=0x00 corrected to 0x01");

        // Wait a few clock cycles and verify it stays corrected
        repeat(5) @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Continuous validation: day should remain 0x01 after correction");
        end

        // Write another invalid day (BCD invalid: 0x3A)
        wb_write({16'd2024, 8'd6, 8'h3A});
        check_day(8'h01, "Continuous validation: day=0x3A corrected to 0x01");

        // Wait a few clock cycles and verify
        repeat(5) @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Continuous validation: day should remain 0x01 after BCD correction");
        end

        // Write day > 31 (0x35)
        wb_write({16'd2024, 8'd6, 8'h35});
        check_day(8'h01, "Continuous validation: day=0x35 (>31) corrected to 0x01");

        // Wait and verify persistence
        repeat(5) @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Continuous validation: day should remain 0x01 after overflow correction");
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
