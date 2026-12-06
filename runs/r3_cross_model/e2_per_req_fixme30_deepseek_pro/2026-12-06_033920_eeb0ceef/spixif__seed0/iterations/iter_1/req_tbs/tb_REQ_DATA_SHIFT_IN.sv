`timescale 1ns / 1ps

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

    // Testbench local variables
    integer     test_num;

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // DUT instantiation
    SPIxIF u_dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .TD   (TD),
        .MISO (MISO),
        .FRE  (FRE),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI)
    );

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------

    // Apply reset and initialize all inputs
    task automatic apply_reset();
        Rst  <= 1'b1;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b001;  // Use non-zero rate for reliable SCK edge detection
        DAV  <= 1'b0;
        TD   <= 9'h000;
        MISO <= 1'b0;
        repeat(5) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Configure SPI parameters
    task automatic configure_spi(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Start a transaction: assert DAV with given TD, then deassert DAV after one cycle
    task automatic start_transaction(input [8:0] td_val);
        DAV <= 1'b1;
        TD  <= td_val;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'h000;
    endtask

    // Wait until FWE is asserted (indicating received data is ready)
    task automatic wait_for_fwe();
        integer timeout;
        timeout = 50000;
        while (FWE !== 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout = timeout - 1;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE assertion");
        end
    endtask

    // Wait for a specific number of clock cycles
    task automatic wait_clks(input integer n);
        repeat(n) @(posedge Clk);
    endtask

    // -----------------------------------------------------------------------
    // Drive MISO for a full transaction based on SPI mode and bit order
    // This task handles the correct edge timing per SPI mode.
    // It drives the first bit before the first sampling edge, then updates
    // MISO after each sampling edge (before the next sampling edge).
    // -----------------------------------------------------------------------
    task automatic drive_miso_transaction(
        input [7:0] rx_data,
        input        lsb_first,
        input [1:0]  spi_mode
    );
        integer i;
        reg     sample_on_posedge;  // 1 = sample on posedge SCK, 0 = sample on negedge SCK
        reg     change_on_posedge;  // 1 = change on posedge SCK, 0 = change on negedge SCK

        // Determine sampling and change edges based on SPI mode
        case (spi_mode)
            2'b00: begin // CPOL=0, CPHA=0: sample on posedge, change on negedge
                sample_on_posedge = 1'b1;
                change_on_posedge = 1'b0;
            end
            2'b01: begin // CPOL=0, CPHA=1: sample on negedge, change on posedge
                sample_on_posedge = 1'b0;
                change_on_posedge = 1'b1;
            end
            2'b10: begin // CPOL=1, CPHA=0: sample on posedge, change on negedge
                sample_on_posedge = 1'b1;
                change_on_posedge = 1'b0;
            end
            2'b11: begin // CPOL=1, CPHA=1: sample on negedge, change on posedge
                sample_on_posedge = 1'b0;
                change_on_posedge = 1'b1;
            end
            default: begin
                sample_on_posedge = 1'b1;
                change_on_posedge = 1'b0;
            end
        endcase

        // Drive the first bit immediately after SS goes low (before first sampling edge)
        if (lsb_first)
            MISO <= rx_data[0];
        else
            MISO <= rx_data[7];

        // For each subsequent bit, wait for the sampling edge (data is captured),
        // then drive the next bit on the change edge.
        for (i = 1; i < 8; i = i + 1) begin
            // Wait for the sampling edge (where DUT captures MISO)
            if (sample_on_posedge)
                @(posedge SCK);
            else
                @(negedge SCK);

            // Now wait for the change edge to drive the next bit
            if (change_on_posedge)
                @(posedge SCK);
            else
                @(negedge SCK);

            // Drive the next bit
            if (lsb_first)
                MISO <= rx_data[i];
            else
                MISO <= rx_data[7 - i];
        end

        // Wait for the final sampling edge (8th bit)
        if (sample_on_posedge)
            @(posedge SCK);
        else
            @(negedge SCK);
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first capture (Mode 0)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: LSB-first capture (Mode 0)");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b001); // LSB=1, Mode=0, Rate=1

        tx_data = 8'b10110010;
        rx_data = 8'b01001101;

        start_transaction({1'b0, tx_data});

        // Wait for SS to go low
        wait(SS === 1'b0);
        @(posedge Clk); // Small delay to ensure DUT is ready

        drive_miso_transaction(rx_data, 1'b1, 2'b00);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        // Wait a few cycles and check FWE deasserts
        wait_clks(10);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture: FWE did not deassert after transaction");
        end

        $display("  LSB-first capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first capture (Mode 0)
    // -----------------------------------------------------------------------
    task automatic test_msb_first_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: MSB-first capture (Mode 0)");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b001); // LSB=0, Mode=0, Rate=1

        tx_data = 8'b10110010;
        rx_data = 8'b01001101;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b0, 2'b00);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        wait_clks(10);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture: FWE did not deassert after transaction");
        end

        $display("  MSB-first capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MISO captured high (all ones) - LSB first, Mode 0
    // -----------------------------------------------------------------------
    task automatic test_miso_captured_high();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: MISO captured high (all ones)");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b001);

        tx_data = 8'h00;
        rx_data = 8'hFF;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        // Drive MISO high for all bits
        MISO <= 1'b1;
        drive_miso_transaction(rx_data, 1'b1, 2'b00);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MISO captured high PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MISO captured low (all zeros) - LSB first, Mode 0
    // -----------------------------------------------------------------------
    task automatic test_miso_captured_low();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: MISO captured low (all zeros)");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b001);

        tx_data = 8'h00;
        rx_data = 8'h00;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        MISO <= 1'b0;
        drive_miso_transaction(rx_data, 1'b1, 2'b00);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured low: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MISO captured low PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with alternating MISO pattern (checkerboard) - Mode 0
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_alternating();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: LSB-first alternating MISO pattern");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b001);

        tx_data = 8'h00;
        rx_data = 8'b10101010;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b1, 2'b00);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first alternating: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  LSB-first alternating PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first with alternating MISO pattern - Mode 0
    // -----------------------------------------------------------------------
    task automatic test_msb_first_alternating();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: MSB-first alternating MISO pattern");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b001);

        tx_data = 8'h00;
        rx_data = 8'b01010101;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b0, 2'b00);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first alternating: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MSB-first alternating PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: Verify RD holds value after transaction
    // -----------------------------------------------------------------------
    task automatic test_rd_holds_value();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: RD holds value after transaction");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b001);

        tx_data = 8'h00;
        rx_data = 8'hA5;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b1, 2'b00);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD holds value: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        // Wait several cycles and check RD still holds the value
        wait_clks(50);
        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD holds value: RD changed after transaction. Expected 0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  RD holds value PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: Multiple consecutive transactions
    // -----------------------------------------------------------------------
    task automatic test_multiple_transactions();
        reg [7:0] tx_data;
        reg [7:0] rx_data1;
        reg [7:0] rx_data2;

        $display("Running test: Multiple consecutive transactions");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b001);

        // First transaction
        tx_data  = 8'h00;
        rx_data1 = 8'h3C;

        start_transaction({1'b0, tx_data});
        wait(SS === 1'b0);
        @(posedge Clk);
        drive_miso_transaction(rx_data1, 1'b1, 2'b00);
        wait_for_fwe();

        if (RD !== rx_data1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Multiple transactions (1st): Expected RD=0x%02h, got 0x%02h", rx_data1, RD);
        end

        // Wait for SS to go high, then start second transaction
        wait(SS === 1'b1);
        wait_clks(20);

        // Second transaction
        tx_data  = 8'h00;
        rx_data2 = 8'hC3;

        start_transaction({1'b0, tx_data});
        wait(SS === 1'b0);
        @(posedge Clk);
        drive_miso_transaction(rx_data2, 1'b1, 2'b00);
        wait_for_fwe();

        if (RD !== rx_data2) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Multiple transactions (2nd): Expected RD=0x%02h, got 0x%02h", rx_data2, RD);
        end

        $display("  Multiple consecutive transactions PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with Mode 1 (CPOL=0, CPHA=1)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_mode1();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: LSB-first capture with Mode 1");
        apply_reset();
        configure_spi(1'b1, 2'b01, 3'b001); // LSB=1, Mode=1

        tx_data = 8'h00;
        rx_data = 8'h6B;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b1, 2'b01);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first Mode 1: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  LSB-first Mode 1 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first with Mode 2 (CPOL=1, CPHA=0)
    // -----------------------------------------------------------------------
    task automatic test_msb_first_mode2();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: MSB-first capture with Mode 2");
        apply_reset();
        configure_spi(1'b0, 2'b10, 3'b001); // LSB=0, Mode=2

        tx_data = 8'h00;
        rx_data = 8'h9E;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b0, 2'b10);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first Mode 2: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MSB-first Mode 2 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with Mode 3 (CPOL=1, CPHA=1)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_mode3();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: LSB-first capture with Mode 3");
        apply_reset();
        configure_spi(1'b1, 2'b11, 3'b001); // LSB=1, Mode=3

        tx_data = 8'h00;
        rx_data = 8'h47;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b1, 2'b11);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first Mode 3: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  LSB-first Mode 3 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: Verify FRE behavior during capture
    // -----------------------------------------------------------------------
    task automatic test_fre_during_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: FRE behavior during capture");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b001);

        tx_data = 8'h00;
        rx_data = 8'h55;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        // Drive first bit
        MISO <= rx_data[0];

        // Monitor FRE during the transaction
        for (i = 1; i < 8; i = i + 1) begin
            // Wait for sampling edge (posedge for Mode 0)
            @(posedge SCK);
            // FRE should not be asserted during the transaction (except possibly at the very end)
            if (i < 7 && FRE === 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE asserted prematurely during capture (bit %0d)", i);
            end
            // Wait for change edge (negedge for Mode 0)
            @(negedge SCK);
            MISO <= rx_data[i];
        end

        // Wait for final sampling edge
        @(posedge SCK);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE during capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  FRE during capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first with Mode 1 (CPOL=0, CPHA=1)
    // -----------------------------------------------------------------------
    task automatic test_msb_first_mode1();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: MSB-first capture with Mode 1");
        apply_reset();
        configure_spi(1'b0, 2'b01, 3'b001); // LSB=0, Mode=1

        tx_data = 8'h00;
        rx_data = 8'hD2;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b0, 2'b01);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first Mode 1: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MSB-first Mode 1 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with Mode 2 (CPOL=1, CPHA=0)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_mode2();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: LSB-first capture with Mode 2");
        apply_reset();
        configure_spi(1'b1, 2'b10, 3'b001); // LSB=1, Mode=2

        tx_data = 8'h00;
        rx_data = 8'hB8;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b1, 2'b10);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first Mode 2: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  LSB-first Mode 2 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first with Mode 3 (CPOL=1, CPHA=1)
    // -----------------------------------------------------------------------
    task automatic test_msb_first_mode3();
        reg [7:0] tx_data;
        reg [7:0] rx_data;

        $display("Running test: MSB-first capture with Mode 3");
        apply_reset();
        configure_spi(1'b0, 2'b11, 3'b001); // LSB=0, Mode=3

        tx_data = 8'h00;
        rx_data = 8'h1F;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);
        @(posedge Clk);

        drive_miso_transaction(rx_data, 1'b0, 2'b11);

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first Mode 3: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MSB-first Mode 3 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        // Initialize
        Clk   = 1'b0;
        Rst   = 1'b1;
        LSB   = 1'b0;
        Mode  = 2'b00;
        Rate  = 3'b001;
        DAV   = 1'b0;
        TD    = 9'h000;
        MISO  = 1'b0;

        // Wait for reset to propagate
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        $display("==============================================");
        $display("Starting REQ_DATA_SHIFT_IN verification");
        $display("==============================================");

        // Run all tests
        test_lsb_first_capture();
        test_msb_first_capture();
        test_miso_captured_high();
        test_miso_captured_low();
        test_lsb_first_alternating();
        test_msb_first_alternating();
        test_rd_holds_value();
        test_multiple_transactions();
        test_lsb_first_mode1();
        test_msb_first_mode2();
        test_lsb_first_mode3();
        test_fre_during_capture();
        test_msb_first_mode1();
        test_lsb_first_mode2();
        test_msb_first_mode3();

        $display("==============================================");
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $display("==============================================");
        $finish;
    end

endmodule
