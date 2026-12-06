`timescale 1ns / 1ps

module tb_REQ_08;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Expected values tracking
    logic prev_charreceived;
    logic expected_charreceived_toggle;

    // SPI mode helpers
    logic cpol, cpha;
    logic sck_sample_edge;  // 1 = posedge, 0 = negedge
    logic sck_shift_edge;   // 1 = posedge, 0 = negedge

    function automatic void set_spi_mode(logic [1:0] m);
        case (m)
            2'b00: begin cpol = 0; cpha = 0; end
            2'b01: begin cpol = 0; cpha = 1; end
            2'b10: begin cpol = 1; cpha = 0; end
            2'b11: begin cpol = 1; cpha = 1; end
        endcase
        sck_sample_edge = (cpha == 0) ? 1'b1 : 1'b0;
        sck_shift_edge  = (cpha == 0) ? 1'b0 : 1'b1;
    endfunction

    // Task to wait for a specific sck edge with timeout
    task automatic wait_sck_edge(logic edge_type);
        int timeout;
        timeout = 100000;
        if (edge_type) begin
            while (timeout > 0 && sck !== 1'b1) begin
                @(sck or negedge clk);
                timeout = timeout - 1;
            end
            if (timeout == 0) $fatal(1, "FAIL: [REQ_08] Timeout waiting for posedge sck");
            // Edge detected, wait one more delta to stabilize
            @(posedge sck);
        end else begin
            while (timeout > 0 && sck !== 1'b0) begin
                @(sck or negedge clk);
                timeout = timeout - 1;
            end
            if (timeout == 0) $fatal(1, "FAIL: [REQ_08] Timeout waiting for negedge sck");
            @(negedge sck);
        end
    endtask

    // Task to reset DUT
    task automatic do_reset();
        rst <= 1;
        wr <= 0;
        rd <= 0;
        data_oe <= 0;
        data_drive <= '0;
        prescaller <= 3'd1;  // Use prescaler=1 to slow SCK and avoid races
        lsbfirst <= 0;
        mode <= 2'b00;
        miso <= 0;
        res_senderr <= 0;
        @(posedge clk);
        rst <= 0;
        @(posedge clk);
        // Capture initial charreceived state after reset
        prev_charreceived = charreceived;
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(logic [WORD_LEN-1:0] d);
        data_oe <= 1;
        data_drive <= d;
        wr <= 1;
        @(posedge clk);
        wr <= 0;
        data_oe <= 0;
        @(posedge clk);
    endtask

    // Task to queue data while busy (write during busy)
    task automatic queue_data_during_busy(logic [WORD_LEN-1:0] d);
        data_oe <= 1;
        data_drive <= d;
        wr <= 1;
        @(posedge clk);
        wr <= 0;
        data_oe <= 0;
    endtask

    // Task to read received data and verify
    task automatic read_and_check(logic [WORD_LEN-1:0] expected_rx);
        logic [WORD_LEN-1:0] read_val;
        rd <= 1;
        @(posedge clk);
        read_val = data;
        rd <= 0;
        @(posedge clk);
        if (read_val !== expected_rx) begin
            $fatal(1, "FAIL: [REQ_08] Received data mismatch. Expected: %b, Got: %b", expected_rx, read_val);
        end
    endtask

    // Task to check charreceived toggled
    task automatic check_charreceived_toggle();
        @(posedge clk);
        if (charreceived === prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_08] charreceived should toggle after word complete");
        end
        prev_charreceived = charreceived;
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = '0;
        prescaller = 3'd1;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;

        // Apply reset
        @(posedge clk);
        rst = 0;
        @(posedge clk);
        prev_charreceived = charreceived;

        // Check initial state
        if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_08] SS should be high after reset");
        if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_08] Buffer should be empty after reset");

        // ============================================
        // Test 1: msb_mosi_phase (MSB first, mode 0)
        // ============================================
        $display("Test 1: msb_mosi_phase (MSB first, mode 0)");
        test_msb_mosi_phase();

        // ============================================
        // Test 2: lsb_mosi_phase (LSB first, mode 0)
        // ============================================
        $display("Test 2: lsb_mosi_phase (LSB first, mode 0)");
        test_lsb_mosi_phase();

        // ============================================
        // Test 3: word_complete (MSB first, mode 0)
        // ============================================
        $display("Test 3: word_complete (MSB first, mode 0)");
        test_word_complete();

        // ============================================
        // Test 4: word_complete_no_more_data (MSB first, mode 0)
        // ============================================
        $display("Test 4: word_complete_no_more_data (MSB first, mode 0)");
        test_word_complete_no_more_data();

        // ============================================
        // Test 5: word_complete_queued_data (MSB first, mode 0)
        // ============================================
        $display("Test 5: word_complete_queued_data (MSB first, mode 0)");
        test_word_complete_queued_data();

        // ============================================
        // Test 6: SPI mode 1 (CPOL=0, CPHA=1) MSB first
        // ============================================
        $display("Test 6: SPI mode 1 (CPOL=0, CPHA=1) MSB first");
        test_mode1_msb();

        // ============================================
        // Test 7: SPI mode 2 (CPOL=1, CPHA=0) MSB first
        // ============================================
        $display("Test 7: SPI mode 2 (CPOL=1, CPHA=0) MSB first");
        test_mode2_msb();

        // ============================================
        // Test 8: SPI mode 3 (CPOL=1, CPHA=1) MSB first
        // ============================================
        $display("Test 8: SPI mode 3 (CPOL=1, CPHA=1) MSB first");
        test_mode3_msb();

        // ============================================
        // Test 9: LSB first, mode 1
        // ============================================
        $display("Test 9: LSB first, mode 1");
        test_mode1_lsb();

        // ============================================
        // Test 10: LSB first, mode 2
        // ============================================
        $display("Test 10: LSB first, mode 2");
        test_mode2_lsb();

        // ============================================
        // Test 11: LSB first, mode 3
        // ============================================
        $display("Test 11: LSB first, mode 3");
        test_mode3_lsb();

        $display("PASS: [REQ_08]");
        $finish;
    end

    // ============================================
    // Test implementations
    // ============================================

    task automatic test_msb_mosi_phase();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 0;
        prescaller <= 3'd1;
        set_spi_mode(2'b00);

        tx_data = 8'b10110010;
        rx_data = 8'b01001101;
        miso <= rx_data[7];

        write_data(tx_data);

        // Wait for SS to go low
        @(negedge ss);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_08] SS should be low during transaction");

        // For mode 0: CPOL=0, CPHA=0
        // MOSI should be driven with MSB before first sck edge
        @(posedge clk);
        if (mosi !== tx_data[7]) $fatal(1, "FAIL: [REQ_08] MSB first: MOSI should have MSB before first sck edge. Expected: %b, Got: %b", tx_data[7], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            // Wait for sample edge (posedge for mode 0)
            wait_sck_edge(sck_sample_edge);
            @(posedge clk);
            if (mosi !== tx_data[7-i]) $fatal(1, "FAIL: [REQ_08] MSB first: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[7-i], mosi);

            // Wait for shift edge (negedge for mode 0)
            wait_sck_edge(sck_shift_edge);
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[7-(i+1)]) $fatal(1, "FAIL: [REQ_08] MSB first: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[7-(i+1)], mosi);
            end

            // Drive next miso bit after sample edge
            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        // Wait for transaction to complete (SS goes high)
        @(posedge ss);
        if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_08] SS should be high after transaction");

        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    task automatic test_lsb_mosi_phase();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 1;
        prescaller <= 3'd1;
        set_spi_mode(2'b00);

        tx_data = 8'b10110010;
        rx_data = 8'b01001101;
        miso <= rx_data[0];

        write_data(tx_data);

        @(negedge ss);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_08] SS should be low during transaction");

        // For LSB first, first bit is tx_data[0]
        @(posedge clk);
        if (mosi !== tx_data[0]) $fatal(1, "FAIL: [REQ_08] LSB first: MOSI should have LSB before first sck edge. Expected: %b, Got: %b", tx_data[0], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            @(posedge clk);
            if (mosi !== tx_data[i]) $fatal(1, "FAIL: [REQ_08] LSB first: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[i], mosi);

            wait_sck_edge(sck_shift_edge);
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[i+1]) $fatal(1, "FAIL: [REQ_08] LSB first: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[i+1], mosi);
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_08] SS should be high after transaction");

        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    task automatic test_word_complete();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 0;
        prescaller <= 3'd1;
        set_spi_mode(2'b00);

        tx_data = 8'b11110000;
        rx_data = 8'b00001111;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        // After last shift edge, SS should go high and module returns to idle
        @(posedge ss);
        if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_08] word_complete: SS should deassert after word complete");

        check_charreceived_toggle();
        read_and_check(rx_data);

        // Check buffer is empty (no more data queued)
        if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_08] word_complete: Buffer should be empty after single word");
    endtask

    task automatic test_word_complete_no_more_data();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 0;
        prescaller <= 3'd1;
        set_spi_mode(2'b00);

        tx_data = 8'b10101010;
        rx_data = 8'b01010101;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        // After word complete, SS should go high
        @(posedge ss);
        if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data: SS should deassert");

        // Module should be idle
        if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data: Buffer should be empty");

        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    task automatic test_word_complete_queued_data();
        logic [WORD_LEN-1:0] tx_data1;
        logic [WORD_LEN-1:0] tx_data2;
        logic [WORD_LEN-1:0] rx_data1;
        logic [WORD_LEN-1:0] rx_data2;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 0;
        prescaller <= 3'd1;
        set_spi_mode(2'b00);

        tx_data1 = 8'b11001100;
        tx_data2 = 8'b00110011;
        rx_data1 = 8'b10101010;
        rx_data2 = 8'b01010101;

        miso <= rx_data1[7];

        // Write first data
        write_data(tx_data1);

        @(negedge ss);

        // During first transaction, queue second data after a few bits
        for (i = 0; i < 3; i++) begin
            wait_sck_edge(sck_sample_edge);
            wait_sck_edge(sck_shift_edge);
            miso <= rx_data1[7-(i+1)];
        end

        // Queue second data while busy
        queue_data_during_busy(tx_data2);

        // Continue first transaction
        for (i = 3; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                miso <= rx_data1[7-(i+1)];
            end
        end

        // First word complete: SS should NOT deassert because queued data exists
        // Wait a few clock cycles to see if SS stays low
        repeat(10) @(posedge clk);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: SS should stay low when queued data exists");

        // charreceived should toggle for first word
        check_charreceived_toggle();

        // Verify first received data
        read_and_check(rx_data1);

        // Now second transaction should be in progress
        // Set miso for second transaction before the first SCK edge of second word
        miso <= rx_data2[7];

        // Complete second transaction
        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                miso <= rx_data2[7-(i+1)];
            end
        end

        // Second word complete: SS should deassert
        @(posedge ss);
        if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: SS should deassert after second word");

        // charreceived should toggle again
        check_charreceived_toggle();

        // Verify second received data
        read_and_check(rx_data2);

        // Buffer should be empty
        if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: Buffer should be empty after all words");
    endtask

    // SPI Mode 1: CPOL=0, CPHA=1
    task automatic test_mode1_msb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b01;
        lsbfirst <= 0;
        prescaller <= 3'd1;
        set_spi_mode(2'b01);

        tx_data = 8'b10011001;
        rx_data = 8'b01100110;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        // For mode 1: data sampled on negedge, shifted on posedge
        @(posedge clk);
        if (mosi !== tx_data[7]) $fatal(1, "FAIL: [REQ_08] Mode1 MSB: MOSI should have MSB before first sck edge. Expected: %b, Got: %b", tx_data[7], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge); // negedge for mode 1
            @(posedge clk);
            if (mosi !== tx_data[7-i]) $fatal(1, "FAIL: [REQ_08] Mode1 MSB: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[7-i], mosi);

            wait_sck_edge(sck_shift_edge); // posedge for mode 1
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[7-(i+1)]) $fatal(1, "FAIL: [REQ_08] Mode1 MSB: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[7-(i+1)], mosi);
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        @(posedge ss);
        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    // SPI Mode 2: CPOL=1, CPHA=0
    task automatic test_mode2_msb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b10;
        lsbfirst <= 0;
        prescaller <= 3'd1;
        set_spi_mode(2'b10);

        tx_data = 8'b11000011;
        rx_data = 8'b00111100;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        // For mode 2: sck idle high, data sampled on negedge, shifted on posedge
        @(posedge clk);
        if (mosi !== tx_data[7]) $fatal(1, "FAIL: [REQ_08] Mode2 MSB: MOSI should have MSB before first sck edge. Expected: %b, Got: %b", tx_data[7], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge); // negedge for mode 2
            @(posedge clk);
            if (mosi !== tx_data[7-i]) $fatal(1, "FAIL: [REQ_08] Mode2 MSB: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[7-i], mosi);

            wait_sck_edge(sck_shift_edge); // posedge for mode 2
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[7-(i+1)]) $fatal(1, "FAIL: [REQ_08] Mode2 MSB: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[7-(i+1)], mosi);
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        @(posedge ss);
        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    // SPI Mode 3: CPOL=1, CPHA=1
    task automatic test_mode3_msb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b11;
        lsbfirst <= 0;
        prescaller <= 3'd1;
        set_spi_mode(2'b11);

        tx_data = 8'b11100001;
        rx_data = 8'b00011110;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        // For mode 3: sck idle high, data sampled on posedge, shifted on negedge
        @(posedge clk);
        if (mosi !== tx_data[7]) $fatal(1, "FAIL: [REQ_08] Mode3 MSB: MOSI should have MSB before first sck edge. Expected: %b, Got: %b", tx_data[7], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge); // posedge for mode 3
            @(posedge clk);
            if (mosi !== tx_data[7-i]) $fatal(1, "FAIL: [REQ_08] Mode3 MSB: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[7-i], mosi);

            wait_sck_edge(sck_shift_edge); // negedge for mode 3
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[7-(i+1)]) $fatal(1, "FAIL: [REQ_08] Mode3 MSB: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[7-(i+1)], mosi);
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        @(posedge ss);
        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    // LSB first, mode 1
    task automatic test_mode1_lsb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b01;
        lsbfirst <= 1;
        prescaller <= 3'd1;
        set_spi_mode(2'b01);

        tx_data = 8'b10011001;
        rx_data = 8'b01100110;
        miso <= rx_data[0];

        write_data(tx_data);

        @(negedge ss);

        @(posedge clk);
        if (mosi !== tx_data[0]) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: MOSI should have LSB before first sck edge. Expected: %b, Got: %b", tx_data[0], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            @(posedge clk);
            if (mosi !== tx_data[i]) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[i], mosi);

            wait_sck_edge(sck_shift_edge);
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[i+1]) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[i+1], mosi);
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    // LSB first, mode 2
    task automatic test_mode2_lsb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b10;
        lsbfirst <= 1;
        prescaller <= 3'd1;
        set_spi_mode(2'b10);

        tx_data = 8'b11000011;
        rx_data = 8'b00111100;
        miso <= rx_data[0];

        write_data(tx_data);

        @(negedge ss);

        @(posedge clk);
        if (mosi !== tx_data[0]) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: MOSI should have LSB before first sck edge. Expected: %b, Got: %b", tx_data[0], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            @(posedge clk);
            if (mosi !== tx_data[i]) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[i], mosi);

            wait_sck_edge(sck_shift_edge);
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[i+1]) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[i+1], mosi);
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

    // LSB first, mode 3
    task automatic test_mode3_lsb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b11;
        lsbfirst <= 1;
        prescaller <= 3'd1;
        set_spi_mode(2'b11);

        tx_data = 8'b11100001;
        rx_data = 8'b00011110;
        miso <= rx_data[0];

        write_data(tx_data);

        @(negedge ss);

        @(posedge clk);
        if (mosi !== tx_data[0]) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: MOSI should have LSB before first sck edge. Expected: %b, Got: %b", tx_data[0], mosi);

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            @(posedge clk);
            if (mosi !== tx_data[i]) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: MOSI bit %0d mismatch after sample edge. Expected: %b, Got: %b", i, tx_data[i], mosi);

            wait_sck_edge(sck_shift_edge);
            @(posedge clk);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[i+1]) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: MOSI bit %0d mismatch after shift edge. Expected: %b, Got: %b", i+1, tx_data[i+1], mosi);
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        check_charreceived_toggle();
        read_and_check(rx_data);
    endtask

endmodule
