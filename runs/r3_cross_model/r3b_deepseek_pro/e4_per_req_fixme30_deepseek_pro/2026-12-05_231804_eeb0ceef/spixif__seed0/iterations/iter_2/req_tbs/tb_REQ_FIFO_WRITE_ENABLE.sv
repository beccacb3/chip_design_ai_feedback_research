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

    // Internal test variables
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

    // Determine the SCK edge on which the DUT samples MISO based on SPI mode
    // Mode[1] = CPOL, Mode[0] = CPHA
    // CPHA=0: data sampled on first (leading) edge of SCK
    // CPHA=1: data sampled on second (trailing) edge of SCK
    // CPOL=0: leading edge is posedge, trailing edge is negedge
    // CPOL=1: leading edge is negedge, trailing edge is posedge
    function automatic bit sample_on_posedge(input [1:0] spi_mode);
        if (spi_mode[0] == 1'b0) begin
            // CPHA=0: leading edge
            return (spi_mode[1] == 1'b0);
        end else begin
            // CPHA=1: trailing edge
            return (spi_mode[1] == 1'b1);
        end
    endfunction

    // Determine the SCK edge on which the DUT changes MOSI (opposite of sample edge)
    function automatic bit drive_on_posedge(input [1:0] spi_mode);
        if (spi_mode[0] == 1'b0) begin
            // CPHA=0: drive on trailing edge
            return (spi_mode[1] == 1'b1);
        end else begin
            // CPHA=1: drive on leading edge
            return (spi_mode[1] == 1'b0);
        end
    endfunction

    // Helper: drive MISO bit stream synchronized to DUT's SCK
    // Uses system clock to detect SCK edges and drives MISO before the DUT samples it
    task drive_miso_byte_synced(input [7:0] data, input bit lsb, input [1:0] spi_mode);
        integer i;
        reg sample_pos;
        reg [7:0] bit_data;
        reg prev_sck;
        reg curr_sck;
        reg sck_edge_detected;
        reg bit_driven;

        sample_pos = sample_on_posedge(spi_mode);
        bit_data = data;

        // Wait for SS to go low (transaction start)
        while (SS !== 1'b0) begin
            @(posedge Clk);
        end

        // Initialize prev_sck to current SCK value after SS goes low
        prev_sck = SCK;

        // Drive bits on the appropriate SCK sampling edges
        for (i = 0; i < 8; i++) begin
            bit_driven = 1'b0;
            // Wait for the target SCK edge, driving MISO on the system clock edge
            // that detects the SCK transition, before the DUT samples it
            while (!bit_driven) begin
                @(posedge Clk);
                curr_sck = SCK;
                sck_edge_detected = 1'b0;

                if (sample_pos) begin
                    // Detect posedge of SCK
                    if (curr_sck === 1'b1 && prev_sck === 1'b0) begin
                        sck_edge_detected = 1'b1;
                    end
                end else begin
                    // Detect negedge of SCK
                    if (curr_sck === 1'b0 && prev_sck === 1'b1) begin
                        sck_edge_detected = 1'b1;
                    end
                end

                if (sck_edge_detected) begin
                    // Drive the next MISO bit on this system clock edge
                    // The DUT samples on the same SCK edge but uses the value
                    // present at that moment; driving here ensures setup time
                    if (lsb) begin
                        MISO <= bit_data[i];
                    end else begin
                        MISO <= bit_data[7 - i];
                    end
                    bit_driven = 1'b1;
                end

                prev_sck = curr_sck;
            end
        end

        // After driving all 8 bits, wait for SS to go high (transaction end)
        while (SS !== 1'b1) begin
            @(posedge Clk);
        end
        // Deassert MISO after transaction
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
    // Returns received data in rd_val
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
                // Drive MISO data synchronized to SCK
                drive_miso_byte_synced(miso_data, lsb, mode_in);
            end
            begin
                // Start transaction
                start_transaction(td_val);
                // Wait for FWE assertion
                wait_fwe_asserted(50000);
                // Capture RD after FWE is asserted
                @(posedge Clk);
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
        td_byte   = 9'h100;  // TD[8]=1, data=0x00
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        if (captured_rd !== miso_byte) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] MSB-first Mode0: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd);
        end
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
        reg [7:0] dummy_rd;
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
        fork
            begin
                drive_miso_byte_synced(8'h00, 1'b0, 2'b00);
            end
            begin
                wait_fwe_asserted(50000);
            end
        join

        // 4. After transaction completes and FWE asserts, it should deassert
        wait_clks(5);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE did not deassert after transaction completion");
        end
        $display("  After transaction: FWE deasserted (correct)");

        // 5. Without DAV assertion, FWE should never assert
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        check_fwe_not_asserted(100);
        $display("  Without DAV: FWE remains 0 (correct)");

        // 6. With DAV but check FWE is not asserted immediately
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
        // Wait for completion (MISO=0 by default, drive it synced)
        fork
            begin
                drive_miso_byte_synced(8'h00, 1'b0, 2'b00);
            end
            begin
                wait_fwe_asserted(50000);
            end
        join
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
