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
    reg [7:0] shift_capture;
    integer   bit_idx;
    integer   test_num;

    // Task: Apply reset
    task automatic apply_reset();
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

    // Task: Start a transaction and wait for completion
    // We drive DAV high with TD, then wait for FWE to indicate received data is ready.
    // During the transaction, we drive MISO according to the expected bit pattern.
    // This task handles the entire SPI frame from DAV assertion to FWE assertion.
    task automatic run_transaction(
        input [8:0] td_val,
        input [7:0] miso_pattern,
        input        lsb_first
    );
        reg [7:0] miso_shift;
        integer   i;
        reg       prev_sck;
        reg       sck_edge_detected;
        reg       bit_captured;
        reg [3:0] bit_count;
        reg       transaction_active;

        // Load expected data
        expected_RD = miso_pattern;
        miso_shift = miso_pattern;
        bit_count = 0;
        transaction_active = 1'b0;
        prev_sck = SCK;
        bit_captured = 1'b0;

        // Assert DAV with TD
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'd0;

        // Wait for SS to go low (transaction start)
        wait(SS == 1'b0);
        transaction_active = 1'b1;

        // Now monitor SCK edges and drive MISO accordingly
        // We need to capture 8 bits. The DUT samples MISO on specific SCK edges.
        // According to SPI modes, data is captured on one edge and shifted on the other.
        // For simplicity, we drive MISO on the opposite edge of where DUT samples,
        // but here we just set MISO to the correct bit before each sampling edge.
        // We'll detect SCK edges and update MISO.
        while (bit_count < 8) begin
            @(posedge Clk);
            if (transaction_active && (SCK != prev_sck)) begin
                // SCK edge detected
                if (lsb_first) begin
                    // LSB first: first bit is miso_shift[0]
                    MISO <= miso_shift[0];
                    miso_shift = {1'b0, miso_shift[7:1]};
                end else begin
                    // MSB first: first bit is miso_shift[7]
                    MISO <= miso_shift[7];
                    miso_shift = {miso_shift[6:0], 1'b0};
                end
                bit_count = bit_count + 1;
            end
            prev_sck = SCK;
            // Check if FWE asserted (transaction complete)
            if (FWE == 1'b1) begin
                // Transaction complete, check RD
                if (RD !== expected_RD) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch. Expected: %h, Got: %h", expected_RD, RD);
                end
                transaction_active = 1'b0;
                // Wait one more cycle to ensure stability
                @(posedge Clk);
                break;
            end
        end

        // If FWE not yet asserted, wait for it
        if (transaction_active) begin
            wait(FWE == 1'b1);
            if (RD !== expected_RD) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch after wait. Expected: %h, Got: %h", expected_RD, RD);
            end
            @(posedge Clk);
        end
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
        test_num = 0;

        // Apply reset
        apply_reset();

        // Test 1: LSB-first capture with alternating pattern (0x55 = 01010101)
        $display("Test 1: LSB-first capture, MISO pattern 0x55");
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)
        run_transaction(9'h100, 8'h55, 1'b1); // TD[8]=1 for write, data=0x00, MISO=0x55
        check_rd(8'h55);
        $display("Test 1 PASSED");

        // Test 2: LSB-first capture with alternating pattern (0xAA = 10101010)
        $display("Test 2: LSB-first capture, MISO pattern 0xAA");
        run_transaction(9'h100, 8'hAA, 1'b1);
        check_rd(8'hAA);
        $display("Test 2 PASSED");

        // Test 3: MSB-first capture with pattern 0x55
        $display("Test 3: MSB-first capture, MISO pattern 0x55");
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0
        run_transaction(9'h100, 8'h55, 1'b0);
        check_rd(8'h55);
        $display("Test 3 PASSED");

        // Test 4: MSB-first capture with pattern 0xAA
        $display("Test 4: MSB-first capture, MISO pattern 0xAA");
        run_transaction(9'h100, 8'hAA, 1'b0);
        check_rd(8'hAA);
        $display("Test 4 PASSED");

        // Test 5: MISO captured all high (0xFF) - LSB first
        $display("Test 5: LSB-first, MISO all high (0xFF)");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hFF, 1'b1);
        check_rd(8'hFF);
        $display("Test 5 PASSED");

        // Test 6: MISO captured all low (0x00) - LSB first
        $display("Test 6: LSB-first, MISO all low (0x00)");
        run_transaction(9'h100, 8'h00, 1'b1);
        check_rd(8'h00);
        $display("Test 6 PASSED");

        // Test 7: MISO captured all high (0xFF) - MSB first
        $display("Test 7: MSB-first, MISO all high (0xFF)");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hFF, 1'b0);
        check_rd(8'hFF);
        $display("Test 7 PASSED");

        // Test 8: MISO captured all low (0x00) - MSB first
        $display("Test 8: MSB-first, MISO all low (0x00)");
        run_transaction(9'h100, 8'h00, 1'b0);
        check_rd(8'h00);
        $display("Test 8 PASSED");

        // Test 9: LSB-first with specific pattern 0xA3 (10100011)
        $display("Test 9: LSB-first, MISO pattern 0xA3");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hA3, 1'b1);
        check_rd(8'hA3);
        $display("Test 9 PASSED");

        // Test 10: MSB-first with specific pattern 0xC7 (11000111)
        $display("Test 10: MSB-first, MISO pattern 0xC7");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hC7, 1'b0);
        check_rd(8'hC7);
        $display("Test 10 PASSED");

        // Test 11: LSB-first with pattern 0x01 (single bit high at LSB position)
        $display("Test 11: LSB-first, MISO pattern 0x01");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h01, 1'b1);
        check_rd(8'h01);
        $display("Test 11 PASSED");

        // Test 12: MSB-first with pattern 0x80 (single bit high at MSB position)
        $display("Test 12: MSB-first, MISO pattern 0x80");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h80, 1'b0);
        check_rd(8'h80);
        $display("Test 12 PASSED");

        // Test 13: LSB-first with pattern 0x80 (MSB high, LSB low)
        $display("Test 13: LSB-first, MISO pattern 0x80");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h80, 1'b1);
        check_rd(8'h80);
        $display("Test 13 PASSED");

        // Test 14: MSB-first with pattern 0x01 (LSB high, MSB low)
        $display("Test 14: MSB-first, MISO pattern 0x01");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h01, 1'b0);
        check_rd(8'h01);
        $display("Test 14 PASSED");

        // Test 15: Different SPI mode (Mode=1) - LSB first
        $display("Test 15: Mode=1, LSB-first, MISO pattern 0x5A");
        configure_spi(1'b1, 2'b01, 3'b000);
        run_transaction(9'h100, 8'h5A, 1'b1);
        check_rd(8'h5A);
        $display("Test 15 PASSED");

        // Test 16: Different SPI mode (Mode=2) - MSB first
        $display("Test 16: Mode=2, MSB-first, MISO pattern 0x3C");
        configure_spi(1'b0, 2'b10, 3'b000);
        run_transaction(9'h100, 8'h3C, 1'b0);
        check_rd(8'h3C);
        $display("Test 16 PASSED");

        // Test 17: Different SPI mode (Mode=3) - LSB first
        $display("Test 17: Mode=3, LSB-first, MISO pattern 0x69");
        configure_spi(1'b1, 2'b11, 3'b000);
        run_transaction(9'h100, 8'h69, 1'b1);
        check_rd(8'h69);
        $display("Test 17 PASSED");

        // Test 18: Slower rate (Rate=1) - LSB first
        $display("Test 18: Rate=1, LSB-first, MISO pattern 0x4B");
        configure_spi(1'b1, 2'b00, 3'b001);
        run_transaction(9'h100, 8'h4B, 1'b1);
        check_rd(8'h4B);
        $display("Test 18 PASSED");

        // Test 19: Slower rate (Rate=2) - MSB first
        $display("Test 19: Rate=2, MSB-first, MISO pattern 0x96");
        configure_spi(1'b0, 2'b00, 3'b010);
        run_transaction(9'h100, 8'h96, 1'b0);
        check_rd(8'h96);
        $display("Test 19 PASSED");

        // Test 20: Back-to-back transactions to ensure ISR resets properly
        $display("Test 20: Back-to-back transactions, LSB-first");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h12, 1'b1);
        check_rd(8'h12);
        run_transaction(9'h100, 8'h34, 1'b1);
        check_rd(8'h34);
        run_transaction(9'h100, 8'h56, 1'b1);
        check_rd(8'h56);
        $display("Test 20 PASSED");

        // Test 21: Back-to-back transactions, MSB-first
        $display("Test 21: Back-to-back transactions, MSB-first");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h78, 1'b0);
        check_rd(8'h78);
        run_transaction(9'h100, 8'h9A, 1'b0);
        check_rd(8'h9A);
        run_transaction(9'h100, 8'hBC, 1'b0);
        check_rd(8'hBC);
        $display("Test 21 PASSED");

        // Test 22: Toggle LSB between transactions
        $display("Test 22: Toggle LSB between transactions");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h0F, 1'b1);
        check_rd(8'h0F);
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hF0, 1'b0);
        check_rd(8'hF0);
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h33, 1'b1);
        check_rd(8'h33);
        $display("Test 22 PASSED");

        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $finish;
    end

endmodule
