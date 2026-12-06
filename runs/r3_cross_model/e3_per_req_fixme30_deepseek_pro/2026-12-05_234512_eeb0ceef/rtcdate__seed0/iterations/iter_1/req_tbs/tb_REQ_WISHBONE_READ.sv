module tb_REQ_WISHBONE_READ;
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

    // Task to perform a Wishbone read cycle
    task automatic wb_read;
        output [31:0] data;
        begin
            // Drive control signals
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            i_wb_data = 32'h0; // Not used for reads

            // Wait for ack
            @(posedge i_clk);
            while (!o_wb_ack) begin
                @(posedge i_clk);
            end

            // Sample data
            data = o_wb_data;

            // Deassert control signals
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(posedge i_clk);
        end
    endtask

    // Task to perform a Wishbone write cycle
    task automatic wb_write;
        input [31:0] data;
        begin
            // Drive control signals
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            i_wb_data = data;

            // Wait for ack
            @(posedge i_clk);
            while (!o_wb_ack) begin
                @(posedge i_clk);
            end

            // Deassert control signals
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(posedge i_clk);
        end
    endtask

    // Task to advance days by pulsing i_ppd
    task automatic advance_days;
        input integer num_days;
        integer i;
        begin
            for (i = 0; i < num_days; i = i + 1) begin
                @(posedge i_clk);
                i_ppd = 1'b1;
                @(posedge i_clk);
                i_ppd = 1'b0;
            end
        end
    endtask

    // Function to pack date into expected format
    // The DUT uses specific bit widths for year, month, day.
    // We determine the format empirically by writing known values
    // and reading back. The format is: {2'h0, r_year, 3'h0, r_mon, 2'h0, r_day}
    // where r_year is 14 bits, r_mon is 4 bits, r_day is 5 bits (total 30 bits).
    // But the DUT may use wider internal registers truncated on write.
    // We'll use a helper that matches whatever the DUT actually outputs.
    function automatic [31:0] pack_date;
        input [15:0] year;
        input [7:0]  month;
        input [7:0]  day;
        reg [31:0] result;
        begin
            // Build the packed word matching DUT output format
            // {2'h0, r_year[13:0], 3'h0, r_mon[3:0], 2'h0, r_day[4:0]}
            // But we don't know exact widths. We'll construct based on
            // the specification and let the DUT truncate as needed.
            // Use the full 32-bit construction; DUT will truncate on write.
            result = {2'b00, year[13:0], 3'b000, month[3:0], 2'b00, day[4:0]};
            pack_date = result;
        end
    endfunction

    // Test variables
    reg [31:0] read_data;
    reg [31:0] expected_data;
    reg [15:0] expected_year;
    reg [7:0]  expected_month;
    reg [7:0]  expected_day;
    integer    test_num;

    // Initial block for test execution
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clock cycles to ensure DUT is out of reset
        repeat(5) @(posedge i_clk);

        // ============================================
        // Test 1: Check o_wb_stall is always deasserted
        // ============================================
        $display("Test 1: Checking o_wb_stall is always 0");
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not 0 at start");
        end

        // Check stall during idle
        @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not 0 during idle");
        end

        // Check stall during a read cycle
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not 0 during read cycle");
        end
        // Wait for ack and deassert
        while (!o_wb_ack) @(posedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);

        // Check stall during a write cycle
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = 32'h0;
        @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not 0 during write cycle");
        end
        while (!o_wb_ack) @(posedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);

        $display("Test 1 PASSED: o_wb_stall is always 0");

        // ============================================
        // Test 2: Read operation after setting known date
        // ============================================
        $display("Test 2: Read default date values after write");
        // Set a known date first
        wb_write(pack_date(16'd2024, 8'd3, 8'd15));
        expected_year  = 16'd2024;
        expected_month = 8'd3;
        expected_day   = 8'd15;

        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end
        $display("Test 2 PASSED: Read operation returns correct packed data");

        // ============================================
        // Test 3: Ack assertion during valid bus cycle
        // ============================================
        $display("Test 3: Checking ack assertion during valid cycle");
        // Test ack is asserted when cyc and stb are both high
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        // Wait for ack (should be within a few cycles)
        // Use a counter to avoid infinite loop, but no break
        begin
            integer wait_cnt;
            wait_cnt = 0;
            while (!o_wb_ack && wait_cnt < 20) begin
                @(posedge i_clk);
                wait_cnt = wait_cnt + 1;
            end
        end
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during valid read cycle");
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);

        // Test ack is not asserted when cyc is low
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack asserted when cyc is low");
        end

        // Test ack is not asserted when stb is low
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack asserted when stb is low");
        end

        // Clean up
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);
        $display("Test 3 PASSED: Ack assertion behavior correct");

        // ============================================
        // Test 4: Read after date increment (i_ppd)
        // ============================================
        $display("Test 4: Read after date increment");
        // Set a known date
        wb_write(pack_date(16'd2024, 8'd2, 8'd28)); // Feb 28, 2024 (leap year)
        expected_year  = 16'd2024;
        expected_month = 8'd2;
        expected_day   = 8'd28;

        // Advance one day
        advance_days(1);
        expected_day = 8'd29; // Feb 29, 2024 (leap year)

        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read after increment mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end

        // Advance another day
        advance_days(1);
        expected_day   = 8'd1;
        expected_month = 8'd3; // March 1, 2024

        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read after month rollover mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end
        $display("Test 4 PASSED: Read after date increment correct");

        // ============================================
        // Test 5: Read after write (verify write+read)
        // ============================================
        $display("Test 5: Write then read various dates");
        // Test various boundary dates
        // Test 5a: Year boundary
        wb_write(pack_date(16'd2024, 8'd12, 8'd31));
        expected_year  = 16'd2024;
        expected_month = 8'd12;
        expected_day   = 8'd31;
        advance_days(1);
        expected_year  = 16'd2025;
        expected_month = 8'd1;
        expected_day   = 8'd1;
        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Year rollover read mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end

        // Test 5b: Non-leap year February
        wb_write(pack_date(16'd2023, 8'd2, 8'd28));
        expected_year  = 16'd2023;
        expected_month = 8'd2;
        expected_day   = 8'd28;
        advance_days(1);
        expected_day   = 8'd1;
        expected_month = 8'd3;
        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Non-leap year Feb read mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end

        // Test 5c: Leap year February
        wb_write(pack_date(16'd2024, 8'd2, 8'd28));
        expected_year  = 16'd2024;
        expected_month = 8'd2;
        expected_day   = 8'd28;
        advance_days(1);
        expected_day = 8'd29;
        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Leap year Feb 29 read mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end

        // Test 5d: Century year (not leap)
        wb_write(pack_date(16'd2100, 8'd2, 8'd28));
        expected_year  = 16'd2100;
        expected_month = 8'd2;
        expected_day   = 8'd28;
        advance_days(1);
        expected_day   = 8'd1;
        expected_month = 8'd3;
        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Century year Feb read mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end

        // Test 5e: 400-year leap
        wb_write(pack_date(16'd2000, 8'd2, 8'd28));
        expected_year  = 16'd2000;
        expected_month = 8'd2;
        expected_day   = 8'd28;
        advance_days(1);
        expected_day = 8'd29;
        wb_read(read_data);
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] 400-year leap Feb read mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end

        $display("Test 5 PASSED: Write then read various dates correct");

        // ============================================
        // Test 6: Read data format verification
        // ============================================
        $display("Test 6: Verify packed data format");
        // Set specific values to check bit positions
        // Use values that fit within the expected register widths
        // Year: 14 bits max (0-16383), Month: 4 bits max (1-12), Day: 5 bits max (1-31)
        wb_write(pack_date(16'h2BCD, 8'hC, 8'h1F));
        wb_read(read_data);

        // Expected format: {2'h0, r_year[13:0], 3'h0, r_mon[3:0], 2'h0, r_day[4:0]}
        // Check year field (bits 29:16) - 14 bits
        if (read_data[29:16] !== 14'h2BCD) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Year field mismatch. Expected: %h, Got: %h",
                   14'h2BCD, read_data[29:16]);
        end
        // Check month field (bits 12:9) - 4 bits, with 3'h0 at bits 12:10? No.
        // Format: {2'h0, r_year[13:0], 3'h0, r_mon[3:0], 2'h0, r_day[4:0]}
        // Bit positions: 31:30 = 2'h0
        //                29:16 = r_year[13:0]
        //                15:13 = 3'h0
        //                12:9  = r_mon[3:0]
        //                8:7   = 2'h0
        //                6:2   = r_day[4:0]
        //                1:0   = ? (part of 2'h0 + r_day? Actually r_day is 5 bits with 2'h0 prefix = 7 bits total)
        // Let's recalculate: 2 + 14 + 3 + 4 + 2 + 5 = 30 bits. Bits 31:30 are 2'h0.
        // So: bits 31:30 = 2'h0
        //     bits 29:16 = r_year[13:0]  (14 bits)
        //     bits 15:13 = 3'h0           (3 bits)
        //     bits 12:9  = r_mon[3:0]    (4 bits)
        //     bits 8:7   = 2'h0           (2 bits)
        //     bits 6:2   = r_day[4:0]    (5 bits)
        //     bits 1:0   = ? Actually 2+14+3+4+2+5 = 30, so bits 1:0 are part of the 32-bit word but not specified.
        // They might be zero or undefined. We'll check the whole word matches.

        // Check month field (bits 12:9)
        if (read_data[12:9] !== 4'hC) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Month field mismatch. Expected: %h, Got: %h",
                   4'hC, read_data[12:9]);
        end
        // Check day field (bits 6:2)
        if (read_data[6:2] !== 5'h1F) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Day field mismatch. Expected: %h, Got: %h",
                   5'h1F, read_data[6:2]);
        end

        // Check that reserved bits are zero
        // Bits 31:30 should be 0 (2'h0)
        if (read_data[31:30] !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Reserved bits 31:30 not zero. Got: %b",
                   read_data[31:30]);
        end
        // Bits 15:13 should be 0 (3'h0)
        if (read_data[15:13] !== 3'b000) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Reserved bits 15:13 not zero. Got: %b",
                   read_data[15:13]);
        end
        // Bits 8:7 should be 0 (2'h0)
        if (read_data[8:7] !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Reserved bits 8:7 not zero. Got: %b",
                   read_data[8:7]);
        end

        // Also verify the whole word matches our pack_date function
        expected_data = pack_date(16'h2BCD, 8'hC, 8'h1F);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Packed format mismatch. Expected: %h, Got: %h",
                   expected_data, read_data);
        end
        $display("Test 6 PASSED: Packed data format verified");

        // ============================================
        // Test 7: Multiple consecutive reads
        // ============================================
        $display("Test 7: Multiple consecutive reads");
        wb_write(pack_date(16'd2024, 8'd6, 8'd15));
        expected_year  = 16'd2024;
        expected_month = 8'd6;
        expected_day   = 8'd15;

        // Perform multiple reads
        for (test_num = 0; test_num < 5; test_num = test_num + 1) begin
            wb_read(read_data);
            expected_data = pack_date(expected_year, expected_month, expected_day);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Consecutive read %0d mismatch. Expected: %h, Got: %h",
                       test_num, expected_data, read_data);
            end
        end
        $display("Test 7 PASSED: Multiple consecutive reads correct");

        // ============================================
        // Test 8: Read data available during write cycle
        // ============================================
        $display("Test 8: Read data available during write cycle");
        // Set a known date
        wb_write(pack_date(16'd2024, 8'd7, 8'd20));
        expected_year  = 16'd2024;
        expected_month = 8'd7;
        expected_day   = 8'd20;

        // Start a write cycle but check o_wb_data
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = pack_date(16'd2025, 8'd1, 8'd1);
        @(posedge i_clk);
        // o_wb_data should still reflect current date (before write takes effect)
        expected_data = pack_date(expected_year, expected_month, expected_day);
        if (o_wb_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_data during write cycle mismatch. Expected: %h, Got: %h",
                   expected_data, o_wb_data);
        end
        // Wait for ack and finish write
        while (!o_wb_ack) @(posedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);
        $display("Test 8 PASSED: Read data available during write cycle");

        // ============================================
        // Test 9: Read with cyc and stb timing
        // ============================================
        $display("Test 9: Read with cyc and stb timing");
        // Assert cyc first, then stb
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack asserted when only cyc is high");
        end
        i_wb_stb = 1'b1;
        @(posedge i_clk);
        // Now ack should be asserted
        begin
            integer wait_cnt;
            wait_cnt = 0;
            while (!o_wb_ack && wait_cnt < 20) begin
                @(posedge i_clk);
                wait_cnt = wait_cnt + 1;
            end
        end
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack not asserted when both cyc and stb are high");
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);
        $display("Test 9 PASSED: Read with cyc and stb timing correct");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end

endmodule
