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

    // Clock generation: 10 time units period
    always #5 i_clk = ~i_clk;

    // Wishbone write task
    task automatic wb_write(input logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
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
    // day is in bits [7:0], month [15:8], year [31:16]
    function automatic logic [7:0] get_day(logic [31:0] wb_data);
        return wb_data[7:0];
    endfunction

    // Check day value via Wishbone read, allowing one extra clock for validation
    task automatic check_day(input logic [7:0] expected, input string reason);
        logic [31:0] rd_data;
        // Wait one posedge to allow DUT validation logic to settle after write
        @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== expected) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s - Expected day=0x%0h (%0d), got 0x%0h (%0d)",
                   reason, expected, expected, get_day(rd_data), get_day(rd_data));
        end
    endtask

    // Initialization
    initial begin
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clocks to stabilize
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: day_zero
        // Write day=0 via Wishbone, then check that day is reset to 1
        // ------------------------------------------------------------
        // First, set a known valid BCD date: year=2024, month=5, day=0x12 (BCD valid, 18 decimal)
        wb_write({16'd2024, 8'd5, 8'h12});
        check_day(8'h12, "day_zero: initial valid day check");

        // Now write day=0
        wb_write({16'd2024, 8'd5, 8'h00});
        // After write, the DUT should validate and reset day to 1
        check_day(8'h01, "day_zero: day=0 should be reset to 1");

        // ------------------------------------------------------------
        // Test 2: day_overflow (day > 31)
        // Write day=32 (0x32, BCD lower nibble valid but value > 31), check reset to 1
        // ------------------------------------------------------------
        wb_write({16'd2024, 8'd5, 8'h32});
        check_day(8'h01, "day_overflow: day=0x32 (32 decimal) should be reset to 1");

        // Also test day=0x99 (BCD valid but 99 > 31)
        wb_write({16'd2024, 8'd5, 8'h99});
        check_day(8'h01, "day_overflow: day=0x99 (99 decimal) should be reset to 1");

        // Test day=0x40 (64 decimal, > 31)
        wb_write({16'd2024, 8'd5, 8'h40});
        check_day(8'h01, "day_overflow: day=0x40 (64 decimal) should be reset to 1");

        // ------------------------------------------------------------
        // Test 3: day_bcd_invalid
        // BCD ones digit > 9 means lower nibble > 4'b1001
        // Examples: 0x1A (lower nibble 0xA), 0x0F (lower 0xF)
        // ------------------------------------------------------------
        // day = 8'h1A (lower nibble = 0xA > 9)
        wb_write({16'd2024, 8'd5, 8'h1A});
        check_day(8'h01, "day_bcd_invalid: day=0x1A should be reset to 1");

        // day = 8'h0F (lower nibble = 0xF > 9)
        wb_write({16'd2024, 8'd5, 8'h0F});
        check_day(8'h01, "day_bcd_invalid: day=0x0F should be reset to 1");

        // day = 8'h2B (lower nibble = 0xB > 9)
        wb_write({16'd2024, 8'd5, 8'h2B});
        check_day(8'h01, "day_bcd_invalid: day=0x2B should be reset to 1");

        // day = 8'h3D (lower nibble = 0xD > 9)
        wb_write({16'd2024, 8'd5, 8'h3D});
        check_day(8'h01, "day_bcd_invalid: day=0x3D should be reset to 1");

        // day = 8'hA5 (upper nibble invalid, lower nibble valid)
        wb_write({16'd2024, 8'd5, 8'hA5});
        check_day(8'h01, "day_bcd_invalid: day=0xA5 should be reset to 1");

        // day = 8'hFA (both nibbles invalid)
        wb_write({16'd2024, 8'd5, 8'hFA});
        check_day(8'h01, "day_bcd_invalid: day=0xFA should be reset to 1");

        // ------------------------------------------------------------
        // Test 4: Valid BCD days are NOT reset
        // ------------------------------------------------------------
        // day = 8'h19 (BCD valid, 19 decimal, <= 31)
        wb_write({16'd2024, 8'd5, 8'h19});
        check_day(8'h19, "day_bcd_valid: day=0x19 should remain 0x19");

        // day = 8'h31 (BCD valid, 31 decimal, <= 31)
        wb_write({16'd2024, 8'd5, 8'h31});
        check_day(8'h31, "day_bcd_valid: day=0x31 should remain 0x31");

        // day = 8'h09 (BCD valid, 9 decimal)
        wb_write({16'd2024, 8'd5, 8'h09});
        check_day(8'h09, "day_bcd_valid: day=0x09 should remain 0x09");

        // day = 8'h01 (BCD valid, 1 decimal)
        wb_write({16'd2024, 8'd5, 8'h01});
        check_day(8'h01, "day_bcd_valid: day=0x01 should remain 0x01");

        // day = 8'h28 (BCD valid, 28 decimal)
        wb_write({16'd2024, 8'd5, 8'h28});
        check_day(8'h28, "day_bcd_valid: day=0x28 should remain 0x28");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_DAY_VALIDATION]");
        $finish;
    end

endmodule
