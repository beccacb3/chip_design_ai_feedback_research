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
        // Write month = 13, verify corrected to 1
        // ------------------------------------------------------------
        $display("Test: month_overflow (13)");
        wb_write(build_wdata(8'd13));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_overflow(13): expected month=1, got %0d", current_month);
        end

        // Also test month = 255 (max 8-bit)
        $display("Test: month_overflow (255)");
        wb_write(build_wdata(8'd255));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd1) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_overflow(255): expected month=1, got %0d", current_month);
        end

        // ------------------------------------------------------------
        // Scenario: month_bcd_invalid
        // BCD ones digit > 9 means lower nibble > 4'b1001
        // Examples: 8'h1A (26 decimal), 8'hA0 (160 decimal), 8'h0A (10 decimal)
        // All should be reset to 1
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

        // Also test a valid month to ensure correction logic doesn't break normal operation
        $display("Test: valid month (5)");
        wb_write(build_wdata(8'd5));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd5) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] valid month(5): expected month=5, got %0d", current_month);
        end

        // Test valid month 12
        $display("Test: valid month (12)");
        wb_write(build_wdata(8'd12));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd12) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] valid month(12): expected month=12, got %0d", current_month);
        end

        // Test valid month 10 (BCD valid)
        $display("Test: valid month (10)");
        wb_write(build_wdata(8'd10));
        wb_read(read_data);
        current_month = get_month(read_data);
        if (current_month != 8'd10) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] valid month(10): expected month=10, got %0d", current_month);
        end

        // All checks passed
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

endmodule
