module tb_REQ_MONTH_VALIDATION;

    // DUT signals
    logic        i_clk;
    logic        i_ppd;
    logic        i_wb_cyc;
    logic        i_wb_stb;
    logic        i_wb_we;
    logic [31:0] i_wb_data;
    logic        o_wb_ack;
    logic        o_wb_stall;
    logic [31:0] o_wb_data;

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

    // Helper to read month field from o_wb_data
    // According to spec, o_wb_data format: {year[15:0], month[7:0], day[7:0]}
    // We'll extract month from bits [15:8]
    function automatic logic [7:0] get_month(logic [31:0] wb_data);
        return wb_data[15:8];
    endfunction

    // Helper to build write data with specific month, keeping day=1, year=2024
    function automatic logic [31:0] build_wdata(input logic [7:0] mon);
        logic [15:0] year;
        logic [7:0]  day;
        year = 16'd2024;
        day  = 8'd1;
        return {year, mon, day};
    endfunction

    // Test control
    initial begin
        logic [31:0] read_data;
        logic [7:0]  current_month;

        // Initialize all inputs
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait a few cycles for reset/initialization
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Scenario: month_zero
        // Write month = 0, then read back and verify it is corrected to 1
        // ------------------------------------------------------------
        $display("Test: month_zero");
        wb_write(build_wdata(8'd0));
        // After write, the DUT should have corrected month to 1 on the next clock edge
        // Read back to verify
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_zero: expected month=1, got %0d", current_month);
        end

        // ------------------------------------------------------------
        // Scenario: month_overflow (month > 12)
        // Write month = 13 (BCD 0x13), verify corrected to 1
        // ------------------------------------------------------------
        $display("Test: month_overflow (0x13)");
        wb_write(build_wdata(8'h13));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_overflow(0x13): expected month=1, got %0d", current_month);
        end

        // Also test month = 0x99 (BCD 99, clearly > 12)
        $display("Test: month_overflow (0x99)");
        wb_write(build_wdata(8'h99));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_overflow(0x99): expected month=1, got %0d", current_month);
        end

        // ------------------------------------------------------------
        // Scenario: month_bcd_invalid
        // BCD ones digit > 9 means lower nibble > 4'b1001
        // Examples: 8'h1A (ones digit 0xA), 8'hA0 (ones digit 0x0, tens digit 0xA),
        // 8'h0A (ones digit 0xA). All should be reset to 1
        // ------------------------------------------------------------
        $display("Test: month_bcd_invalid (0x1A)");
        wb_write(build_wdata(8'h1A));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_bcd_invalid(0x1A): expected month=1, got %0d", current_month);
        end

        $display("Test: month_bcd_invalid (0xA0)");
        wb_write(build_wdata(8'hA0));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_bcd_invalid(0xA0): expected month=1, got %0d", current_month);
        end

        $display("Test: month_bcd_invalid (0x0A)");
        wb_write(build_wdata(8'h0A));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_bcd_invalid(0x0A): expected month=1, got %0d", current_month);
        end

        // ------------------------------------------------------------
        // Valid month tests using BCD encoding
        // ------------------------------------------------------------
        $display("Test: valid month (0x05)");
        wb_write(build_wdata(8'h05));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'h05) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] valid month(0x05): expected month=0x05, got 0x%0h", current_month);
        end

        $display("Test: valid month (0x10)");
        wb_write(build_wdata(8'h10));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'h10) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] valid month(0x10): expected month=0x10, got 0x%0h", current_month);
        end

        $display("Test: valid month (0x12)");
        wb_write(build_wdata(8'h12));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'h12) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] valid month(0x12): expected month=0x12, got 0x%0h", current_month);
        end

        // All checks passed
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

endmodule
