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

    // Check day value via Wishbone read
    // Day is in bits [7:0] of o_wb_data, stored in BCD format
    task automatic check_day(input logic [7:0] expected_day);
        logic [31:0] rd_data;
        wb_read(rd_data);
        if (rd_data[7:0] != expected_day) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Day mismatch: expected 0x%02h, got 0x%02h",
                   expected_day, rd_data[7:0]);
        end
    endtask

    // Pulse i_ppd for one clock cycle to trigger date increment logic
    // The specification says validation occurs on every clock cycle,
    // but the DUT may only correct invalid values during i_ppd processing.
    // This task provides a controlled way to advance the DUT state.
    task automatic pulse_ppd();
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
        @(negedge i_clk);
    endtask

    // Initialize DUT to a known state with a BCD-valid day
    // Day=0x15 is BCD for 15 (upper nibble 1, lower nibble 5, both <= 9)
    task automatic init_dut();
        wb_write({16'd2024, 8'd6, 8'h15});
        check_day(8'h15);
    endtask

    // Test scenario: day_zero
    task automatic test_day_zero();
        $display("Running test_day_zero...");
        // Write day=0x00 via Wishbone (day value 0)
        wb_write({16'd2024, 8'd6, 8'h00});
        // Allow validation to take effect on next clock cycle(s)
        repeat(2) @(negedge i_clk);
        check_day(8'h01);
        $display("test_day_zero PASSED");
    endtask

    // Test scenario: day_overflow (>31)
    // Day values greater than 31 (in BCD or binary) are reset to 1
    task automatic test_day_overflow();
        $display("Running test_day_overflow...");
        // Write day=0x32 (BCD for 32, > 31)
        wb_write({16'd2024, 8'd6, 8'h32});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        // Write day=0x40 (BCD for 40, > 31)
        wb_write({16'd2024, 8'd6, 8'h40});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        // Write day=0x99 (BCD for 99, > 31)
        wb_write({16'd2024, 8'd6, 8'h99});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        $display("test_day_overflow PASSED");
    endtask

    // Test scenario: day_bcd_invalid (BCD ones digit > 9)
    // Lower nibble (bits [3:0]) > 4'b1001 triggers reset to 1
    task automatic test_day_bcd_invalid();
        logic [7:0] day_val;
        $display("Running test_day_bcd_invalid...");

        // 0x1A: upper nibble 1 (valid), lower nibble 0xA (invalid, >9)
        day_val = 8'h1A;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        // 0x0F: upper nibble 0 (valid), lower nibble 0xF (invalid, >9)
        day_val = 8'h0F;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        // 0x2D: upper nibble 2 (valid), lower nibble 0xD (invalid, >9)
        day_val = 8'h2D;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        // 0x3E: upper nibble 3 (valid), lower nibble 0xE (invalid, >9)
        day_val = 8'h3E;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        // 0xAE: upper nibble 0xA (invalid), lower nibble 0xE (invalid)
        day_val = 8'hAE;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h01);

        // Verify that valid BCD values (both nibbles <= 9) are NOT reset
        // 0x19: upper nibble 1, lower nibble 9 (both valid BCD)
        day_val = 8'h19;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h19);

        // 0x31: upper nibble 3, lower nibble 1 (both valid BCD)
        day_val = 8'h31;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h31);

        // 0x09: upper nibble 0, lower nibble 9 (both valid BCD)
        day_val = 8'h09;
        wb_write({16'd2024, 8'd6, day_val});
        repeat(2) @(negedge i_clk);
        check_day(8'h09);

        $display("test_day_bcd_invalid PASSED");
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

        // Wait for reset-like stabilization
        repeat(5) @(negedge i_clk);

        // Initialize DUT with valid BCD date
        init_dut();

        // Run all test scenarios
        test_day_zero();
        test_day_overflow();
        test_day_bcd_invalid();

        // All tests passed
        $display("PASS: [REQ_DAY_VALIDATION]");
        $finish;
    end

endmodule
