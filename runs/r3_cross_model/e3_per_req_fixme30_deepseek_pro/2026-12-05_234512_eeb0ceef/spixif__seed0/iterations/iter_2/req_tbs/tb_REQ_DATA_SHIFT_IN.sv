module tb_REQ_DATA_SHIFT_IN;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         LSB;
    reg  [1:0]  Mode;
    reg  [2:0]  Rate;
    reg         DAV;
    reg  [8:0]  TD;
    reg         MISO;
    wire        FRE;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;

    // Instantiate DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .MISO(MISO),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Internal state tracking
    reg [7:0] expected_RD;

    // Task: Apply reset
    task automatic apply_reset;
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Configure SPI mode and wait for DUT to be ready
    task automatic configure_spi(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Function: Determine if DUT samples MISO on rising SCK edge for given mode
    // Mode 0: CPOL=0, CPHA=0 -> sample on rising edge (SCK goes 0->1)
    // Mode 1: CPOL=0, CPHA=1 -> sample on falling edge (SCK goes 1->0)
    // Mode 2: CPOL=1, CPHA=0 -> sample on falling edge (SCK goes 1->0)
    // Mode 3: CPOL=1, CPHA=1 -> sample on rising edge (SCK goes 0->1)
    function automatic bit sample_on_rising(input [1:0] spi_mode);
        case (spi_mode)
            2'b00: sample_on_rising = 1'b1;
            2'b01: sample_on_rising = 1'b0;
            2'b10: sample_on_rising = 1'b0;
            2'b11: sample_on_rising = 1'b1;
            default: sample_on_rising = 1'b1;
        endcase
    endfunction

    // Task: Run a single SPI transaction and verify received data
    // Drives MISO on the SCK edge opposite to the sampling edge,
    // ensuring stable data at the sampling edge.
    // Uses direct SCK edge events to avoid race conditions.
    task automatic run_transaction(
        input [8:0] td_val,
        input [7:0] miso_pattern,
        input        lsb_first,
        input [1:0]  spi_mode
    );
        reg [7:0] miso_shift;
        reg [3:0] bit_count;
        reg       sample_rise;
        reg       drive_on_rise;
        reg       transaction_done;
        reg       ss_went_low;
        integer   timeout;

        expected_RD = miso_pattern;
        miso_shift = miso_pattern;
        bit_count = 4'd0;
        transaction_done = 1'b0;
        ss_went_low = 1'b0;
        timeout = 0;

        // Determine sampling edge
        sample_rise = sample_on_rising(spi_mode);
        // Drive MISO on the opposite edge so it's stable at sampling edge
        drive_on_rise = ~sample_rise;

        // Assert DAV with TD
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'd0;

        // Wait for SS to go low (transaction start) with timeout
        timeout = 0;
        while (SS !== 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS to go low");
        end
        ss_went_low = 1'b1;

        // Fork processes: one to drive MISO on SCK edges, one to monitor completion
        fork
            begin
                // Drive MISO on the appropriate SCK edges
                while (bit_count < 8) begin
                    if (drive_on_rise) begin
                        @(posedge SCK);
                    end else begin
                        @(negedge SCK);
                    end
                    // Drive the next bit
                    if (lsb_first) begin
                        MISO <= miso_shift[0];
                        miso_shift = {1'b0, miso_shift[7:1]};
                    end else begin
                        MISO <= miso_shift[7];
                        miso_shift = {miso_shift[6:0], 1'b0};
                    end
                    bit_count = bit_count + 1;
                end
            end

            begin
                // Monitor for transaction completion with timeout
                timeout = 0;
                while (!transaction_done && timeout < 100000) begin
                    @(posedge Clk);
                    if (FWE == 1'b1) begin
                        transaction_done = 1'b1;
                    end
                    timeout = timeout + 1;
                end
                if (timeout >= 100000) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE");
                end
            end
        join

        // Verify received data
        if (RD !== expected_RD) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch. Expected: %h, Got: %h", expected_RD, RD);
        end

        // Wait one extra cycle for stability
        @(posedge Clk);
    endtask

    // Task: Verify RD value directly
    task automatic check_rd(input [7:0] expected);
        if (RD !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD check failed. Expected: %h, Got: %h", expected, RD);
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'd0;
        MISO = 1'b0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        expected_RD = 8'd0;

        // Apply reset
        apply_reset();

        // Test 1: LSB-first capture with alternating pattern (0x55 = 01010101)
        $display("Test 1: LSB-first capture, MISO pattern 0x55");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h55, 1'b1, 2'b00);
        check_rd(8'h55);
        $display("Test 1 PASSED");

        // Test 2: LSB-first capture with alternating pattern (0xAA = 10101010)
        $display("Test 2: LSB-first capture, MISO pattern 0xAA");
        run_transaction(9'h100, 8'hAA, 1'b1, 2'b00);
        check_rd(8'hAA);
        $display("Test 2 PASSED");

        // Test 3: MSB-first capture with pattern 0x55
        $display("Test 3: MSB-first capture, MISO pattern 0x55");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h55, 1'b0, 2'b00);
        check_rd(8'h55);
        $display("Test 3 PASSED");

        // Test 4: MSB-first capture with pattern 0xAA
        $display("Test 4: MSB-first capture, MISO pattern 0xAA");
        run_transaction(9'h100, 8'hAA, 1'b0, 2'b00);
        check_rd(8'hAA);
        $display("Test 4 PASSED");

        // Test 5: MISO captured all high (0xFF) - LSB first
        $display("Test 5: LSB-first, MISO all high (0xFF)");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hFF, 1'b1, 2'b00);
        check_rd(8'hFF);
        $display("Test 5 PASSED");

        // Test 6: MISO captured all low (0x00) - LSB first
        $display("Test 6: LSB-first, MISO all low (0x00)");
        run_transaction(9'h100, 8'h00, 1'b1, 2'b00);
        check_rd(8'h00);
        $display("Test 6 PASSED");

        // Test 7: MISO captured all high (0xFF) - MSB first
        $display("Test 7: MSB-first, MISO all high (0xFF)");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hFF, 1'b0, 2'b00);
        check_rd(8'hFF);
        $display("Test 7 PASSED");

        // Test 8: MISO captured all low (0x00) - MSB first
        $display("Test 8: MSB-first, MISO all low (0x00)");
        run_transaction(9'h100, 8'h00, 1'b0, 2'b00);
        check_rd(8'h00);
        $display("Test 8 PASSED");

        // Test 9: LSB-first with specific pattern 0xA3 (10100011)
        $display("Test 9: LSB-first, MISO pattern 0xA3");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hA3, 1'b1, 2'b00);
        check_rd(8'hA3);
        $display("Test 9 PASSED");

        // Test 10: MSB-first with specific pattern 0xC7 (11000111)
        $display("Test 10: MSB-first, MISO pattern 0xC7");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hC7, 1'b0, 2'b00);
        check_rd(8'hC7);
        $display("Test 10 PASSED");

        // Test 11: LSB-first with pattern 0x01 (single bit high at LSB position)
        $display("Test 11: LSB-first, MISO pattern 0x01");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h01, 1'b1, 2'b00);
        check_rd(8'h01);
        $display("Test 11 PASSED");

        // Test 12: MSB-first with pattern 0x80 (single bit high at MSB position)
        $display("Test 12: MSB-first, MISO pattern 0x80");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h80, 1'b0, 2'b00);
        check_rd(8'h80);
        $display("Test 12 PASSED");

        // Test 13: LSB-first with pattern 0x80 (MSB high, LSB low)
        $display("Test 13: LSB-first, MISO pattern 0x80");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h80, 1'b1, 2'b00);
        check_rd(8'h80);
        $display("Test 13 PASSED");

        // Test 14: MSB-first with pattern 0x01 (LSB high, MSB low)
        $display("Test 14: MSB-first, MISO pattern 0x01");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h01, 1'b0, 2'b00);
        check_rd(8'h01);
        $display("Test 14 PASSED");

        // Test 15: Different SPI mode (Mode=1) - LSB first
        $display("Test 15: Mode=1, LSB-first, MISO pattern 0x5A");
        configure_spi(1'b1, 2'b01, 3'b000);
        run_transaction(9'h100, 8'h5A, 1'b1, 2'b01);
        check_rd(8'h5A);
        $display("Test 15 PASSED");

        // Test 16: Different SPI mode (Mode=2) - MSB first
        $display("Test 16: Mode=2, MSB-first, MISO pattern 0x3C");
        configure_spi(1'b0, 2'b10, 3'b000);
        run_transaction(9'h100, 8'h3C, 1'b0, 2'b10);
        check_rd(8'h3C);
        $display("Test 16 PASSED");

        // Test 17: Different SPI mode (Mode=3) - LSB first
        $display("Test 17: Mode=3, LSB-first, MISO pattern 0x69");
        configure_spi(1'b1, 2'b11, 3'b000);
        run_transaction(9'h100, 8'h69, 1'b1, 2'b11);
        check_rd(8'h69);
        $display("Test 17 PASSED");

        // Test 18: Slower rate (Rate=1) - LSB first
        $display("Test 18: Rate=1, LSB-first, MISO pattern 0x4B");
        configure_spi(1'b1, 2'b00, 3'b001);
        run_transaction(9'h100, 8'h4B, 1'b1, 2'b00);
        check_rd(8'h4B);
        $display("Test 18 PASSED");

        // Test 19: Slower rate (Rate=2) - MSB first
        $display("Test 19: Rate=2, MSB-first, MISO pattern 0x96");
        configure_spi(1'b0, 2'b00, 3'b010);
        run_transaction(9'h100, 8'h96, 1'b0, 2'b00);
        check_rd(8'h96);
        $display("Test 19 PASSED");

        // Test 20: Back-to-back transactions to ensure ISR resets properly
        $display("Test 20: Back-to-back transactions, LSB-first");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h12, 1'b1, 2'b00);
        check_rd(8'h12);
        run_transaction(9'h100, 8'h34, 1'b1, 2'b00);
        check_rd(8'h34);
        run_transaction(9'h100, 8'h56, 1'b1, 2'b00);
        check_rd(8'h56);
        $display("Test 20 PASSED");

        // Test 21: Back-to-back transactions, MSB-first
        $display("Test 21: Back-to-back transactions, MSB-first");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h78, 1'b0, 2'b00);
        check_rd(8'h78);
        run_transaction(9'h100, 8'h9A, 1'b0, 2'b00);
        check_rd(8'h9A);
        run_transaction(9'h100, 8'hBC, 1'b0, 2'b00);
        check_rd(8'hBC);
        $display("Test 21 PASSED");

        // Test 22: Toggle LSB between transactions
        $display("Test 22: Toggle LSB between transactions");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h0F, 1'b1, 2'b00);
        check_rd(8'h0F);
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hF0, 1'b0, 2'b00);
        check_rd(8'hF0);
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h33, 1'b1, 2'b00);
        check_rd(8'h33);
        $display("Test 22 PASSED");

        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $finish;
    end

endmodule
