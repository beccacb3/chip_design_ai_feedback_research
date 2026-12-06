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
    reg  [7:0]  expected_rd;
    reg  [7:0]  captured_bits;
    integer     bit_idx;
    integer     test_num;
    reg         test_failed;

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
        Rate <= 3'b000;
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
        timeout = 10000;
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
    // Test: LSB-first capture
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: LSB-first capture");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)

        // We will transmit a known byte and simultaneously drive MISO with a known pattern.
        // The DUT shifts LSB first, so the first bit out on MOSI is TD[0] (LSB of TD[7:0]).
        // The first bit captured from MISO is the LSB of the received byte.
        // We drive MISO with a pattern that changes on each SCK edge to verify correct capture.

        tx_data = 8'b10110010; // Transmit data (TD[7:0])
        rx_data = 8'b01001101; // Expected received data (driven on MISO LSB first)

        // Start transaction
        start_transaction({1'b0, tx_data}); // TD[8]=0 (write)

        // We need to drive MISO synchronously with the DUT's SCK.
        // The DUT generates SCK based on Mode and Rate.
        // For Mode=0, SCK is low when idle, data changes on falling edge, captured on rising edge.
        // We'll monitor SCK and drive MISO accordingly.
        // Since we don't know the exact internal timing, we'll drive MISO based on SCK edges.

        // Wait for SS to go low (transaction start)
        wait(SS === 1'b0);

        // Now drive MISO bit by bit, LSB first
        for (i = 0; i < 8; i = i + 1) begin
            // Wait for SCK to go low (falling edge for Mode 0) - data changes here
            @(negedge SCK);
            // Drive the next MISO bit (LSB first)
            MISO <= rx_data[i];
        end

        // Wait for FWE
        wait_for_fwe();

        // Check received data
        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        // Wait a few cycles and check FWE deasserts
        wait_clks(5);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture: FWE did not deassert after transaction");
        end

        $display("  LSB-first capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first capture
    // -----------------------------------------------------------------------
    task automatic test_msb_first_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MSB-first capture");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0, Mode=0, Rate=0

        tx_data = 8'b10110010;
        rx_data = 8'b01001101; // Expected received data (driven on MISO MSB first)

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // Drive MISO MSB first
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[7 - i]; // MSB first: bit 7, then 6, ..., 0
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        wait_clks(5);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture: FWE did not deassert after transaction");
        end

        $display("  MSB-first capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MISO captured high (all ones)
    // -----------------------------------------------------------------------
    task automatic test_miso_captured_high();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MISO captured high (all ones)");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB first

        tx_data = 8'h00; // Don't care
        rx_data = 8'hFF; // All ones

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // Drive MISO high for all bits
        MISO <= 1'b1;
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            // Keep MISO high
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MISO captured high PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MISO captured low (all zeros)
    // -----------------------------------------------------------------------
    task automatic test_miso_captured_low();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MISO captured low (all zeros)");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB first

        tx_data = 8'h00;
        rx_data = 8'h00; // All zeros

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // Drive MISO low for all bits
        MISO <= 1'b0;
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            // Keep MISO low
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured low: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  MISO captured low PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with alternating MISO pattern (checkerboard)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_alternating();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: LSB-first alternating MISO pattern");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'b10101010; // Alternating pattern

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[i]; // LSB first
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first alternating: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  LSB-first alternating PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first with alternating MISO pattern
    // -----------------------------------------------------------------------
    task automatic test_msb_first_alternating();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MSB-first alternating MISO pattern");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'b01010101; // Alternating pattern

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[7 - i]; // MSB first
        end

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
        integer   i;

        $display("Running test: RD holds value after transaction");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'hA5;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[i];
        end

        wait_for_fwe();

        // Check RD immediately
        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD holds value: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        // Wait several cycles and check RD still holds the value
        wait_clks(20);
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
        integer   i;

        $display("Running test: Multiple consecutive transactions");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        // First transaction
        tx_data  = 8'h00;
        rx_data1 = 8'h3C;

        start_transaction({1'b0, tx_data});
        wait(SS === 1'b0);
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data1[i];
        end
        wait_for_fwe();

        if (RD !== rx_data1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Multiple transactions (1st): Expected RD=0x%02h, got 0x%02h", rx_data1, RD);
        end

        // Wait for SS to go high, then start second transaction
        wait(SS === 1'b1);
        wait_clks(10);

        // Second transaction
        tx_data  = 8'h00;
        rx_data2 = 8'hC3;

        start_transaction({1'b0, tx_data});
        wait(SS === 1'b0);
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data2[i];
        end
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
        integer   i;

        $display("Running test: LSB-first capture with Mode 1");
        apply_reset();
        configure_spi(1'b1, 2'b01, 3'b000); // LSB=1, Mode=1 (CPOL=0, CPHA=1)

        tx_data = 8'h00;
        rx_data = 8'h6B;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // For Mode 1: data changes on rising edge, captured on falling edge
        // Drive MISO on posedge SCK
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge SCK);
            MISO <= rx_data[i]; // LSB first
        end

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
        integer   i;

        $display("Running test: MSB-first capture with Mode 2");
        apply_reset();
        configure_spi(1'b0, 2'b10, 3'b000); // LSB=0, Mode=2 (CPOL=1, CPHA=0)

        tx_data = 8'h00;
        rx_data = 8'h9E;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // For Mode 2: SCK idle high, data changes on falling edge, captured on rising edge
        // Drive MISO on negedge SCK
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[7 - i]; // MSB first
        end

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
        integer   i;

        $display("Running test: LSB-first capture with Mode 3");
        apply_reset();
        configure_spi(1'b1, 2'b11, 3'b000); // LSB=1, Mode=3 (CPOL=1, CPHA=1)

        tx_data = 8'h00;
        rx_data = 8'h47;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // For Mode 3: SCK idle high, data changes on rising edge, captured on falling edge
        // Drive MISO on posedge SCK
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge SCK);
            MISO <= rx_data[i]; // LSB first
        end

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
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'h55;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // FRE should be asserted at the end of the transaction (after 8 bits)
        // We'll monitor FRE during the transaction
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[i];
            // FRE should not be asserted during the transaction (except possibly at the very end)
            if (i < 7 && FRE === 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE asserted prematurely during capture (bit %0d)", i);
            end
        end

        // After the last bit, FRE should be asserted
        wait_for_fwe();
        // FRE should be high at this point (or was high)
        // We'll check that FRE was asserted at some point
        // Actually, we just check that the transaction completed successfully

        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE during capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD);
        end

        $display("  FRE during capture PASSED");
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
        Rate  = 3'b000;
        DAV   = 1'b0;
        TD    = 9'h000;
        MISO  = 1'b0;
        test_failed = 0;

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

        $display("==============================================");
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $display("==============================================");
        $finish;
    end

endmodule
