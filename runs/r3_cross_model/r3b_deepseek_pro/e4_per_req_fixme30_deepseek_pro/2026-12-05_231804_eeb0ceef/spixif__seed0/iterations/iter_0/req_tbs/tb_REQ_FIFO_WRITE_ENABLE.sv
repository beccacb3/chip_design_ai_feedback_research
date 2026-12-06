module tb_REQ_FIFO_WRITE_ENABLE;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    // DUT instantiation
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    // Clock generation: 100 MHz -> 10 ns period
    always #5 Clk = ~Clk;

    // Test control
    integer test_num;
    integer bit_idx;
    reg [7:0] expected_rd;
    reg [7:0] tx_data;
    reg       lsb_first;
    reg [1:0] mode_val;
    reg [2:0] rate_val;

    // Helper: wait for N clock cycles
    task wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper: reset the DUT
    task do_reset();
        Rst  <= 1;
        DAV  <= 0;
        TD   <= 9'h0;
        MISO <= 1'b0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        wait_clks(5);
        Rst  <= 0;
        wait_clks(2);
    endtask

    // Helper: configure SPI parameters
    task configure(input bit lsb, input [1:0] mode_in, input [2:0] rate_in);
        LSB  <= lsb;
        Mode <= mode_in;
        Rate <= rate_in;
        wait_clks(1);
    endtask

    // Helper: start a transaction by asserting DAV with TD
    // Returns after DAV is deasserted (one cycle pulse)
    task start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1;
        @(posedge Clk);
        DAV <= 0;
        TD  <= 9'h0;
    endtask

    // Helper: provide MISO bit stream for a full byte
    // Drives MISO on negedge Clk to avoid races with DUT sampling
    task drive_miso_byte(input [7:0] data, input bit lsb);
        integer i;
        if (lsb) begin
            for (i = 0; i < 8; i++) begin
                @(negedge Clk);
                MISO <= data[i];
            end
        end else begin
            for (i = 7; i >= 0; i--) begin
                @(negedge Clk);
                MISO <= data[i];
            end
        end
        // Return MISO to 0 after byte
        @(negedge Clk);
        MISO <= 1'b0;
    endtask

    // Helper: wait until FWE is asserted, with timeout
    task wait_fwe_asserted(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (FWE !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge Clk);
            cnt++;
        end
        if (cnt >= timeout_cycles) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for FWE assertion");
        end
    endtask

    // Helper: check that FWE is NOT asserted for a given number of cycles
    task check_fwe_not_asserted(input int check_cycles);
        int cnt;
        cnt = 0;
        while (cnt < check_cycles) begin
            @(posedge Clk);
            if (FWE === 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted unexpectedly");
            end
            cnt++;
        end
    endtask

    // Helper: run a complete SPI transaction and verify FWE behavior
    // Returns received data in expected_rd
    task run_spi_transaction(
        input [8:0] td_val,
        input [7:0] miso_data,
        input bit    lsb,
        input [1:0] mode_in,
        input [2:0] rate_in,
        output [7:0] rd_val
    );
        fork
            begin
                // Drive MISO data
                drive_miso_byte(miso_data, lsb);
            end
            begin
                // Start transaction
                start_transaction(td_val);
                // Wait for FWE assertion
                wait_fwe_asserted(5000);
                // Capture RD
                rd_val = RD;
            end
        join
    endtask

    // ============================================================
    // Test: fifo_write_ready
    // Description: Verify FWE is asserted when RdEn is set and
    // terminal count is reached (TC_BitCnt and CE_ISR), indicating
    // a full byte has been received.
    // ============================================================
    task test_fifo_write_ready();
        reg [7:0] captured_rd;
        reg [7:0] miso_byte;
        reg [8:0] td_byte;

        $display("--- Test: fifo_write_ready ---");

        // Test with MSB-first, Mode 0, Rate 0
        configure(1'b0, 2'b00, 3'b000);
        miso_byte = 8'hA5;
        td_byte   = 9'h100;  // TD[8]=1, data=0x00 (data doesn't matter for FWE)
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        // Check received data
        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] MSB-first Mode0: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end

        // FWE should have been asserted (checked in run_spi_transaction)
        $display("  MSB-first Mode0 Rate0: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with LSB-first, Mode 1, Rate 1
        do_reset();
        configure(1'b1, 2'b01, 3'b001);
        miso_byte = 8'h5A;
        td_byte   = 9'h080;
        run_spi_transaction(td_byte, miso_byte, 1'b1, 2'b01, 3'b001, captured_rd);

        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] LSB-first Mode1: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end
        $display("  LSB-first Mode1 Rate1: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with MSB-first, Mode 2, Rate 2
        do_reset();
        configure(1'b0, 2'b10, 3'b010);
        miso_byte = 8'h3C;
        td_byte   = 9'h1FF;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b10, 3'b010, captured_rd);

        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] MSB-first Mode2: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end
        $display("  MSB-first Mode2 Rate2: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with LSB-first, Mode 3, Rate 3
        do_reset();
        configure(1'b1, 2'b11, 3'b011);
        miso_byte = 8'hC3;
        td_byte   = 9'h000;
        run_spi_transaction(td_byte, miso_byte, 1'b1, 2'b11, 3'b011, captured_rd);

        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] LSB-first Mode3: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end
        $display("  LSB-first Mode3 Rate3: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with maximum rate (Rate=7)
        do_reset();
        configure(1'b0, 2'b00, 3'b111);
        miso_byte = 8'hFF;
        td_byte   = 9'h1AA;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b111, captured_rd);

        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Max rate: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end
        $display("  MSB-first Mode0 Rate7: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with all-zero MISO data
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        miso_byte = 8'h00;
        td_byte   = 9'h100;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] All-zero MISO: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end
        $display("  All-zero MISO: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with all-ones MISO data
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        miso_byte = 8'hFF;
        td_byte   = 9'h100;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] All-ones MISO: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end
        $display("  All-ones MISO: FWE asserted correctly, RD=0x%02h", captured_rd);

        $display("  fifo_write_ready: PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_not_ready
    // Description: Verify FWE is NOT asserted when conditions are
    // not met (e.g., during reset, before transaction starts,
    // during transaction but before completion, after reset).
    // ============================================================
    task test_fifo_write_not_ready();
        $display("--- Test: fifo_write_not_ready ---");

        // 1. After reset, FWE should be 0
        do_reset();
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not 0 after reset");
        end
        $display("  After reset: FWE=0 (correct)");

        // 2. Before any transaction, FWE should remain 0
        configure(1'b0, 2'b00, 3'b000);
        check_fwe_not_asserted(20);
        $display("  Before transaction: FWE remains 0 (correct)");

        // 3. During a transaction but before completion, FWE should not assert
        //    We'll start a transaction and check FWE during the first few SCK cycles
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        // Start transaction
        TD  <= 9'h100;
        DAV <= 1;
        @(posedge Clk);
        DAV <= 0;
        TD  <= 9'h0;
        // Wait a few cycles and check FWE is not asserted yet
        check_fwe_not_asserted(50);
        $display("  During transaction (early): FWE remains 0 (correct)");

        // Complete the transaction to clean up state
        // Drive MISO data to allow completion
        fork
            begin
                drive_miso_byte(8'h00, 1'b0);
            end
            begin
                wait_fwe_asserted(5000);
            end
        join

        // 4. After transaction completes and FWE asserts, it should deassert
        //    (FWE is a pulse, check it goes back to 0)
        wait_clks(5);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE did not deassert after transaction completion");
        end
        $display("  After transaction: FWE deasserted (correct)");

        // 5. Without DAV assertion, FWE should never assert
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        // Do not assert DAV, just wait
        check_fwe_not_asserted(100);
        $display("  Without DAV: FWE remains 0 (correct)");

        // 6. With DAV but no MISO clocking (MISO static), FWE should not assert
        //    until the full byte is received. Since we don't drive MISO properly,
        //    the transaction will still complete (MISO is sampled as 0).
        //    Actually, the DUT will still complete the transaction and assert FWE.
        //    To test "not ready", we check that FWE is not asserted BEFORE the
        //    terminal count is reached.
        do_reset();
        configure(1'b0, 2'b00, 3'b111); // Fastest rate
        TD  <= 9'h100;
        DAV <= 1;
        @(posedge Clk);
        DAV <= 0;
        TD  <= 9'h0;
        // Check FWE is not asserted immediately
        if (FWE === 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted immediately after DAV");
        end
        // Wait for completion (MISO=0 by default, so transaction will complete)
        wait_fwe_asserted(5000);
        $display("  FWE not asserted immediately after DAV (correct)");

        $display("  fifo_write_not_ready: PASSED");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        Clk   = 0;
        Rst   = 1;
        DAV   = 0;
        TD    = 9'h0;
        MISO  = 1'b0;
        LSB   = 1'b0;
        Mode  = 2'b00;
        Rate  = 3'b000;

        wait_clks(5);
        Rst = 0;
        wait_clks(2);

        $display("============================================");
        $display("Starting REQ_FIFO_WRITE_ENABLE tests");
        $display("============================================");

        test_fifo_write_ready();
        test_fifo_write_not_ready();

        $display("============================================");
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        $display("============================================");
        $finish;
    end

endmodule
