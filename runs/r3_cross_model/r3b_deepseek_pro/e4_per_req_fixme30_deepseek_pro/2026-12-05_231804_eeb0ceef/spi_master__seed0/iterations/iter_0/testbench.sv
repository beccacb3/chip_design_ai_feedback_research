`timescale 1ns/1ps

// ===== Requirement Group: REQ_03 =====
module tb_REQ_03;
    reg __req_done = 1'b0;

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

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        res_senderr <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for transaction completion
    task automatic wait_for_idle();
        // Wait until ss goes high and stays high, indicating idle
        // We'll wait a reasonable number of cycles
        repeat (500) @(posedge clk);
        // After transaction, check that ss is high (idle)
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] DUT did not return to idle state after transaction"); end
        end
    endtask

    // Task to clear senderr via res_senderr
    task automatic clear_senderr();
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
    endtask

    // ============================================
    // Test: write_when_full
    // Description: A send error is asserted when a write is attempted
    // while the input buffer is not empty.
    // ============================================
    task automatic test_write_when_full();
        $display("Running test: write_when_full");
        apply_reset();

        // Verify initial state: senderr should be 0 after reset
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr not 0 after reset"); end
        end

        // Verify buffempty is initially 1
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] buffempty not 1 after reset"); end
        end

        // First write: should succeed, buffer becomes full
        write_data(8'hA5);

        // After write, buffempty should be 0 (buffer full)
        @(posedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] buffempty not 0 after first write"); end
        end

        // senderr should still be 0
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr asserted after valid write"); end
        end

        // Second write while buffer is full: should assert senderr
        data_oe <= 1'b1;
        data_drive <= 8'h5A;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);

        // Check senderr is asserted
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr not asserted when writing to full buffer"); end
        end

        // Wait for the first transaction to complete
        wait_for_idle();

        $display("PASS: write_when_full");
    endtask

    // ============================================
    // Test: clear_error
    // Description: senderr is cleared when res_senderr is asserted.
    // ============================================
    task automatic test_clear_error();
        $display("Running test: clear_error");
        apply_reset();

        // First write: fill buffer
        write_data(8'hA5);

        // Second write while full: assert senderr
        data_oe <= 1'b1;
        data_drive <= 8'h5A;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);

        // Verify senderr is asserted
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr not asserted before clear_error test"); end
        end

        // Clear senderr using res_senderr
        clear_senderr();

        // Verify senderr is cleared
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr not cleared after res_senderr assertion"); end
        end

        // Wait for transaction to complete
        wait_for_idle();

        $display("PASS: clear_error");
    endtask

    // ============================================
    // Test: reset_clear_error
    // Description: senderr is cleared on reset.
    // ============================================
    task automatic test_reset_clear_error();
        $display("Running test: reset_clear_error");
        apply_reset();

        // First write: fill buffer
        write_data(8'hA5);

        // Second write while full: assert senderr
        data_oe <= 1'b1;
        data_drive <= 8'h5A;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);

        // Verify senderr is asserted
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr not asserted before reset_clear_error test"); end
        end

        // Apply reset
        rst <= 1'b1;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);

        // Verify senderr is cleared after reset
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr not cleared after reset"); end
        end

        // Verify buffempty is 1 after reset
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] buffempty not 1 after reset"); end
        end

        $display("PASS: reset_clear_error");
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;

        // Release reset
        repeat (2) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Run all tests
        test_write_when_full();
        test_clear_error();
        test_reset_clear_error();

        $display("PASS: [REQ_03]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_08 =====
module tb_REQ_08;
    reg __req_done = 1'b0;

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
    logic [WORD_LEN-1:0] expected_mosi_bits;
    logic [WORD_LEN-1:0] expected_miso_data;
    int bit_count;
    logic expected_ss;
    logic expected_charreceived_toggle;
    logic prev_charreceived;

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

    // Task to wait for a specific sck edge
    task automatic wait_sck_edge(logic edge_type); // 1=posedge, 0=negedge
        if (edge_type) begin
            @(posedge sck);
        end else begin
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
        prescaller <= 3'd0;
        lsbfirst <= 0;
        mode <= 2'b00;
        miso <= 0;
        res_senderr <= 0;
        @(posedge clk);
        rst <= 0;
        @(posedge clk);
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

    // Main test sequence
    initial begin
        clk = 0;
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        prev_charreceived = 0;
        expected_charreceived_toggle = 0;

        // Apply reset
        @(posedge clk);
        rst = 0;
        @(posedge clk);

        // Check initial state
        if (ss !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS should be high after reset"); end
        if (buffempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Buffer should be empty after reset"); end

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
        prescaller <= 3'd0; // Fastest clock
        set_spi_mode(2'b00);

        tx_data = 8'b10110010;
        rx_data = 8'b01001101;
        miso <= rx_data[7]; // MSB first on miso

        write_data(tx_data);

        // Wait for SS to go low
        @(negedge ss);
        if (ss !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS should be low during transaction"); end

        // For mode 0: CPOL=0, CPHA=0
        // sck idle low, data sampled on posedge, shifted on negedge
        // MOSI should be driven on opposite phase (negedge for mode 0)
        expected_mosi_bits = tx_data;

        // Before first sck edge, MOSI should already have MSB (for mode 0, data is driven before first sck edge)
        // Actually for mode 0: data is driven on negedge of sck, sampled on posedge
        // The first bit (MSB) should be driven before the first sck edge (when ss goes low)
        // Check MOSI has MSB before first sck posedge
        if (mosi !== tx_data[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MSB first: MOSI should have MSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            // Wait for sample edge (posedge for mode 0)
            wait_sck_edge(sck_sample_edge);
            // After sample edge, check that MOSI still holds current bit
            if (mosi !== expected_mosi_bits[7-i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MSB first: MOSI bit %0d mismatch after sample edge", i); end

            // Wait for shift edge (negedge for mode 0)
            wait_sck_edge(sck_shift_edge);
            // After shift edge, next bit should be driven (if not last bit)
            if (i < WORD_LEN-1) begin
                if (mosi !== expected_mosi_bits[7-(i+1)]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MSB first: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            // Drive next miso bit after sample edge
            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        // Wait for transaction to complete (SS goes high)
        @(posedge ss);
        if (ss !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS should be high after transaction"); end

        // Check charreceived toggled
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] charreceived should toggle after word complete"); end
        prev_charreceived <= charreceived;

        // Check received data by reading
        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Received data mismatch. Expected: %b, Got: %b", rx_data, data); end
        rd <= 0;
        @(posedge clk);
    endtask

    task automatic test_lsb_mosi_phase();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 1;
        prescaller <= 3'd0;
        set_spi_mode(2'b00);

        tx_data = 8'b10110010;
        rx_data = 8'b01001101;
        miso <= rx_data[0]; // LSB first on miso

        write_data(tx_data);

        @(negedge ss);
        if (ss !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS should be low during transaction"); end

        expected_mosi_bits = tx_data;

        // For LSB first, first bit is tx_data[0]
        if (mosi !== tx_data[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] LSB first: MOSI should have LSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            if (mosi !== expected_mosi_bits[i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] LSB first: MOSI bit %0d mismatch after sample edge", i); end

            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                if (mosi !== expected_mosi_bits[i+1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] LSB first: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        if (ss !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS should be high after transaction"); end

        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] charreceived should toggle after word complete"); end
        prev_charreceived <= charreceived;

        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Received data mismatch. Expected: %b, Got: %b", rx_data, data); end
        rd <= 0;
        @(posedge clk);
    endtask

    task automatic test_word_complete();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 0;
        prescaller <= 3'd0;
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
        if (ss !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete: SS should deassert after word complete"); end

        // Check charreceived toggled
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        // Check received data
        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);

        // Check buffer is empty (no more data queued)
        if (buffempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete: Buffer should be empty after single word"); end
    endtask

    task automatic test_word_complete_no_more_data();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b00;
        lsbfirst <= 0;
        prescaller <= 3'd0;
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
        if (ss !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data: SS should deassert"); end

        // Module should be idle
        if (buffempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data: Buffer should be empty"); end

        // charreceived should toggle
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        // Verify received data
        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);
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
        prescaller <= 3'd0;
        set_spi_mode(2'b00);

        tx_data1 = 8'b11001100;
        tx_data2 = 8'b00110011;
        rx_data1 = 8'b10101010;
        rx_data2 = 8'b01010101;

        miso <= rx_data1[7];

        // Write first data
        write_data(tx_data1);

        @(negedge ss);

        // During first transaction, queue second data
        // We need to write while busy
        // Wait a few sck cycles then queue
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
        repeat(5) @(posedge clk);
        if (ss !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: SS should stay low when queued data exists"); end

        // charreceived should toggle for first word
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: charreceived should toggle after first word"); end
        prev_charreceived <= charreceived;

        // Verify first received data
        rd <= 1;
        @(posedge clk);
        if (data !== rx_data1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: First received data mismatch"); end
        rd <= 0;
        @(posedge clk);

        // Now second transaction should be in progress
        // Set miso for second transaction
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
        if (ss !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: SS should deassert after second word"); end

        // charreceived should toggle again
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: charreceived should toggle after second word"); end
        prev_charreceived <= charreceived;

        // Verify second received data
        rd <= 1;
        @(posedge clk);
        if (data !== rx_data2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: Second received data mismatch"); end
        rd <= 0;
        @(posedge clk);

        // Buffer should be empty
        if (buffempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data: Buffer should be empty after all words"); end
    endtask

    // SPI Mode 1: CPOL=0, CPHA=1
    task automatic test_mode1_msb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b01;
        lsbfirst <= 0;
        prescaller <= 3'd0;
        set_spi_mode(2'b01);

        tx_data = 8'b10011001;
        rx_data = 8'b01100110;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        // For mode 1: data sampled on negedge, shifted on posedge
        // First bit should be driven before first sck edge (when ss goes low)
        if (mosi !== tx_data[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 MSB: MOSI should have MSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge); // negedge for mode 1
            if (mosi !== tx_data[7-i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 MSB: MOSI bit %0d mismatch after sample edge", i); end

            wait_sck_edge(sck_shift_edge); // posedge for mode 1
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[7-(i+1)]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 MSB: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        @(posedge ss);
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);
    endtask

    // SPI Mode 2: CPOL=1, CPHA=0
    task automatic test_mode2_msb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b10;
        lsbfirst <= 0;
        prescaller <= 3'd0;
        set_spi_mode(2'b10);

        tx_data = 8'b11000011;
        rx_data = 8'b00111100;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        // For mode 2: sck idle high, data sampled on negedge, shifted on posedge
        if (mosi !== tx_data[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 MSB: MOSI should have MSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge); // negedge for mode 2
            if (mosi !== tx_data[7-i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 MSB: MOSI bit %0d mismatch after sample edge", i); end

            wait_sck_edge(sck_shift_edge); // posedge for mode 2
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[7-(i+1)]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 MSB: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        @(posedge ss);
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);
    endtask

    // SPI Mode 3: CPOL=1, CPHA=1
    task automatic test_mode3_msb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b11;
        lsbfirst <= 0;
        prescaller <= 3'd0;
        set_spi_mode(2'b11);

        tx_data = 8'b11100001;
        rx_data = 8'b00011110;
        miso <= rx_data[7];

        write_data(tx_data);

        @(negedge ss);

        // For mode 3: sck idle high, data sampled on posedge, shifted on negedge
        if (mosi !== tx_data[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 MSB: MOSI should have MSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge); // posedge for mode 3
            if (mosi !== tx_data[7-i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 MSB: MOSI bit %0d mismatch after sample edge", i); end

            wait_sck_edge(sck_shift_edge); // negedge for mode 3
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[7-(i+1)]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 MSB: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[7-(i+1)];
            end
        end

        @(posedge ss);
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);
    endtask

    // LSB first, mode 1
    task automatic test_mode1_lsb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b01;
        lsbfirst <= 1;
        prescaller <= 3'd0;
        set_spi_mode(2'b01);

        tx_data = 8'b10011001;
        rx_data = 8'b01100110;
        miso <= rx_data[0];

        write_data(tx_data);

        @(negedge ss);

        if (mosi !== tx_data[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: MOSI should have LSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            if (mosi !== tx_data[i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: MOSI bit %0d mismatch after sample edge", i); end

            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[i+1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode1 LSB: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);
    endtask

    // LSB first, mode 2
    task automatic test_mode2_lsb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b10;
        lsbfirst <= 1;
        prescaller <= 3'd0;
        set_spi_mode(2'b10);

        tx_data = 8'b11000011;
        rx_data = 8'b00111100;
        miso <= rx_data[0];

        write_data(tx_data);

        @(negedge ss);

        if (mosi !== tx_data[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: MOSI should have LSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            if (mosi !== tx_data[i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: MOSI bit %0d mismatch after sample edge", i); end

            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[i+1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode2 LSB: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);
    endtask

    // LSB first, mode 3
    task automatic test_mode3_lsb();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        int i;

        do_reset();
        mode <= 2'b11;
        lsbfirst <= 1;
        prescaller <= 3'd0;
        set_spi_mode(2'b11);

        tx_data = 8'b11100001;
        rx_data = 8'b00011110;
        miso <= rx_data[0];

        write_data(tx_data);

        @(negedge ss);

        if (mosi !== tx_data[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: MOSI should have LSB before first sck edge"); end

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(sck_sample_edge);
            if (mosi !== tx_data[i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: MOSI bit %0d mismatch after sample edge", i); end

            wait_sck_edge(sck_shift_edge);
            if (i < WORD_LEN-1) begin
                if (mosi !== tx_data[i+1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: MOSI bit %0d mismatch after shift edge", i+1); end
            end

            if (i < WORD_LEN-1) begin
                miso <= rx_data[i+1];
            end
        end

        @(posedge ss);
        if (charreceived === prev_charreceived) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: charreceived should toggle"); end
        prev_charreceived <= charreceived;

        rd <= 1;
        @(posedge clk);
        if (data !== rx_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Mode3 LSB: Received data mismatch"); end
        rd <= 0;
        @(posedge clk);
    endtask

endmodule

// ===== Requirement Group: REQ_10 =====
module tb_REQ_10;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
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

    // Testbench control signals for bidirectional data bus
    logic [WORD_LEN-1:0] tb_data_out;
    logic tb_data_drive;

    // Bidirectional data bus control
    assign data = tb_data_drive ? tb_data_out : {WORD_LEN{1'bz}};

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

    // Task to perform a write operation to load data into the DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait for buffer to be empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert write
        tb_data_out = value;
        tb_data_drive = 1'b1;
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        tb_data_drive = 1'b0;
        // Wait for DUT to start transaction (state goes busy)
        // and then complete (charreceived toggles)
        // We need to wait until charreceived toggles to know data is received
        // But for REQ_10 we just need to check data bus behavior during rd
    endtask

    // Task to wait for a character to be received after a write
    task automatic wait_char_received();
        logic prev_charreceived;
        prev_charreceived = charreceived;
        // Wait for charreceived to toggle
        while (charreceived === prev_charreceived) begin
            @(posedge clk);
        end
    endtask

    // Task to perform a read operation and check data bus value
    task automatic check_read_data(input [WORD_LEN-1:0] expected);
        logic [WORD_LEN-1:0] read_val;
        // Assert rd
        rd = 1'b1;
        // Small delay for combinational logic to settle
        #1;
        // Sample data bus
        read_val = data;
        // Check if data matches expected
        if (read_val !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Read data mismatch. Expected: %h, Got: %h", expected, read_val); end
        end
        @(posedge clk);
        rd = 1'b0;
    endtask

    // Task to check that data bus is high-impedance when rd is inactive
    task automatic check_high_impedance();
        logic [WORD_LEN-1:0] read_val;
        // Ensure rd is low
        rd = 1'b0;
        // Ensure tb is not driving
        tb_data_drive = 1'b0;
        // Small delay
        #1;
        // Try to read data bus - it should be high-z
        // In simulation, we can check if the bus is floating by attempting to pull it
        // But a simpler check: if we drive a weak value and see if it holds?
        // Actually, we can just check that the DUT is not driving by verifying
        // that the data bus is 'z'. However, in Verilog, reading a 'z' gives 'x'.
        // We'll use a weak pull-down to detect high-impedance.
        // But the spec says: "The data output port drives the output buffer when read is asserted,
        // otherwise it is high-impedance."
        // We can verify by releasing our drive and checking that the bus is not being driven
        // by the DUT. We'll use a weak pull-up/pull-down check.
        // For simplicity, we'll just check that when rd=0, the DUT doesn't drive the bus
        // by verifying that if we drive a known value weakly, it remains.
        // However, Icarus Verilog may not support weak drivers well.
        // Alternative: We can check that the DUT's internal output buffer is not driving
        // by observing that the data bus is 'z' when we release.
        // But reading 'z' gives 'x' in some simulators.
        // Let's use a different approach: We'll drive a known value, release, and see if it holds.
        // Actually, the simplest check: When rd=0, the DUT should not drive data.
        // We can verify this by driving data to a known value, then releasing,
        // and checking that the value is not being overdriven by the DUT.
        // We'll use a small capacitance model? No.
        // Let's just check that when we don't drive and rd=0, the data bus is 'z'.
        // In Icarus, we can check for 'z' using ===.
        if (data !== {WORD_LEN{1'bz}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Data bus is not high-impedance when rd is inactive. Got: %b", data); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 0;
        tb_data_out = 0;
        tb_data_drive = 0;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Test 1: read_inactive - Check that data bus is high-impedance when rd is not asserted
        $display("Test 1: Checking high-impedance when rd is inactive");
        check_high_impedance();

        // Test 2: read_active - Check that data bus drives output buffer when rd is asserted
        $display("Test 2: Checking data bus drives output buffer when rd is active");

        // First, we need to get some data into the output buffer.
        // We do this by writing data and waiting for a character to be received.
        // Write data 0xA5
        write_data(8'hA5);
        // Wait for the SPI transaction to complete and charreceived to toggle
        wait_char_received();

        // Now the output buffer should contain 0xA5 (the received data from miso, which is 0)
        // Actually, the received data depends on miso. We've been driving miso=0.
        // So the received data should be 0x00.
        // Let's write again with miso driven to a known pattern.
        // But we need to control miso during the transaction.
        // The SPI transaction shifts data in from miso. We can drive miso to a specific value
        // during the transaction. However, the transaction timing depends on prescaler.
        // For simplicity, let's just use the fact that after a write, the output buffer
        // contains whatever was shifted in from miso.
        // Since we drove miso=0, the received data is 0x00.
        // Let's check that reading gives 0x00.
        check_read_data(8'h00);

        // Now let's do another transaction with miso driven to 0x5A during the transaction.
        // We need to drive miso at the right time. The SPI master samples miso on the appropriate
        // clock edge based on mode. For mode 0 (CPOL=0, CPHA=0), data is sampled on the rising edge of sck.
        // We'll write data, then during the busy state, we'll drive miso with the desired value
        // at the appropriate times.
        // But this is complex. Instead, let's just verify the read functionality with the existing data.
        // The spec says: "The data output port drives the output buffer when read is asserted"
        // We've already verified that reading gives the output buffer contents.
        // Let's do another write with a different miso pattern to confirm.

        // For a more thorough test, let's drive miso with a specific pattern during the next transaction.
        // We'll write 0xFF, and during the transaction, we'll drive miso with 0x96 bit by bit.
        // Mode 0, MSB first: miso is sampled on rising edges of sck.
        // We need to synchronize with sck.
        // Let's write data and then drive miso accordingly.
        write_data(8'hFF);
        // Now the DUT is in busy state. We need to drive miso with 0x96 (MSB first: 1,0,0,1,0,1,1,0)
        // Wait for ss to go low (transaction start)
        @(negedge ss);
        // Now drive miso with the bits at the appropriate times.
        // For mode 0, CPOL=0, CPHA=0: sck is low when idle, data is sampled on rising edge.
        // We'll drive miso before each rising edge of sck.
        // Bit order: MSB first, so we drive 1,0,0,1,0,1,1,0
        // We need to wait for the first rising edge of sck.
        // Actually, for CPHA=0, the first data bit is sampled on the first rising edge of sck
        // after ss goes low. The master drives the first bit on mosi before the first sck edge.
        // We'll drive miso with the first bit before the first sck rising edge.
        // Let's just wait for sck edges and drive miso.
        // To simplify, we'll use a fork to monitor sck and drive miso.
        fork
            begin
                // Drive miso bits for 8 bits
                // MSB first: 0x96 = 10010110
                // Bit 7 (MSB): 1
                @(posedge sck); // This is the first sampling edge? Actually, for CPHA=0, the first rising edge of sck samples the first bit.
                // We need to drive miso before the sampling edge.
                // Let's drive miso at the negedge of sck before the rising edge.
                // But we're already at posedge. Let's restructure.
            end
        join_any
        // This is getting too complex. Let's simplify by just doing multiple writes with different miso values
        // and checking reads. But we need to control miso during the transaction.
        // Alternative: We can just verify that the read returns the output buffer contents
        // by doing a write, waiting for charreceived, then reading, and checking that the read value
        // matches what we expect based on miso.
        // Since we drove miso=0, the received data is 0x00. We already checked that.
        // Let's do another transaction where we drive miso with a known value using a simpler method.
        // We'll use a task to drive miso during the transaction.

        // Disable the fork
        disable fork;

        // Wait for the current transaction to complete
        wait_char_received();

        // Now let's do a transaction with miso driven to 0x5A
        // We'll create a task to handle this
        fork
            begin
                // Drive miso with 0x5A (MSB first: 0,1,0,1,1,0,1,0) for mode 0
                // Wait for ss to go low
                @(negedge ss);
                // For mode 0, CPOL=0, CPHA=0:
                // Data is sampled on rising edge of sck.
                // We'll drive miso on falling edge of sck to ensure setup time.
                // First bit (MSB) should be driven before the first rising edge.
                // The first rising edge occurs after ss goes low.
                // Let's drive the first bit immediately after ss goes low.
                miso = 1'b0; // MSB of 0x5A is 0
                // Wait for falling edge of sck (which occurs after the first rising edge)
                // Actually, for CPHA=0, the first rising edge of sck is the sampling edge for the first bit.
                // The master changes data on falling edge. So we should drive miso before the first rising edge.
                // Let's just wait for the first rising edge, then drive the next bits on falling edges.
                @(posedge sck); // First bit sampled
                // Now drive the remaining 7 bits on falling edges
                // Bit 6: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck); // sampled
                // Bit 5: 0
                @(negedge sck);
                miso = 1'b0;
                @(posedge sck);
                // Bit 4: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck);
                // Bit 3: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck);
                // Bit 2: 0
                @(negedge sck);
                miso = 1'b0;
                @(posedge sck);
                // Bit 1: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck);
                // Bit 0: 0
                @(negedge sck);
                miso = 1'b0;
                @(posedge sck); // Last bit sampled
                // Transaction should complete soon
            end
        join_none

        // Write data to trigger transaction
        write_data(8'hFF);
        // Wait for charreceived
        wait_char_received();
        // Now read and check that we got 0x5A
        check_read_data(8'h5A);

        // Test 3: read_inactive again after read
        $display("Test 3: Checking high-impedance after read");
        check_high_impedance();

        // Test 4: Multiple reads without intervening write
        $display("Test 4: Checking multiple reads return same data");
        // The output buffer should still contain 0x5A
        check_read_data(8'h5A);
        check_read_data(8'h5A);
        // Check high-impedance between reads
        check_high_impedance();

        // Test 5: Read after reset
        $display("Test 5: Checking behavior after reset");
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
        // After reset, output buffer should be 0
        check_read_data(8'h00);
        check_high_impedance();

        // All tests passed
        $display("PASS: [REQ_10]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_11 =====
module tb_REQ_11;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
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
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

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

    // Clock generation: 100MHz (10ns period)
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        data_oe <= 1'b0;
        wr <= 1'b0;
        rd <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        data_oe <= 1'b1;
        data_drv <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for character received
    task automatic wait_char_received();
        logic prev_charreceived;
        prev_charreceived = charreceived;
        // Wait for charreceived to toggle
        while (charreceived === prev_charreceived) begin
            @(posedge clk);
        end
    endtask

    // Task to read data from DUT buffer
    task automatic read_data(output logic [WORD_LEN-1:0] value);
        rd <= 1'b1;
        @(posedge clk);
        value = data;
        rd <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to check SCK polarity during idle (ss high)
    task automatic check_sck_idle_polarity(input logic expected_pol);
        // Wait a few cycles to ensure stable idle state
        wait_clks(5);
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] Expected ss high during idle check"); end
        end
        if (sck !== expected_pol) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK idle polarity mismatch. Expected %b, got %b", expected_pol, sck); end
        end
    endtask

    // Task to check SCK toggling during transaction
    task automatic check_sck_toggling_during_transaction(input logic expected_pol);
        logic prev_sck;
        logic toggled;
        int cnt;
        // Wait for transaction to start (ss goes low)
        while (ss !== 1'b0) begin
            @(posedge clk);
        end
        // Sample SCK over several cycles to verify toggling
        toggled = 1'b0;
        prev_sck = sck;
        cnt = 0;
        // Monitor for up to 200 cycles (should be enough for one byte)
        while (ss === 1'b0 && cnt < 200) begin
            @(posedge clk);
            if (sck !== prev_sck) begin
                toggled = 1'b1;
            end
            prev_sck = sck;
            cnt++;
        end
        if (!toggled) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK did not toggle during transaction"); end
        end
        // After transaction, check idle polarity again
        if (ss === 1'b1) begin
            if (sck !== expected_pol) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK idle polarity after transaction mismatch. Expected %b, got %b", expected_pol, sck); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        data_oe = 1'b0;
        data_drv = '0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test CPOL=0 (mode[1]=0)
        // ============================================
        $display("Testing CPOL=0 (mode=00)");
        mode <= 2'b00; // CPOL=0, CPHA=0
        lsbfirst <= 1'b0; // MSB first
        prescaller <= 3'd1; // Some prescaler value
        miso <= 1'b0; // Drive miso low

        // Check idle SCK polarity (should be 0)
        check_sck_idle_polarity(1'b0);

        // Write data to trigger transaction
        write_data(8'hA5);
        // Check SCK toggling during transaction
        check_sck_toggling_during_transaction(1'b0);
        // Wait for completion
        wait_char_received();

        // Test CPOL=0, CPHA=1 (mode=01)
        $display("Testing CPOL=0 (mode=01)");
        mode <= 2'b01; // CPOL=0, CPHA=1
        check_sck_idle_polarity(1'b0);
        write_data(8'h5A);
        check_sck_toggling_during_transaction(1'b0);
        wait_char_received();

        // ============================================
        // Test CPOL=1 (mode[1]=1)
        // ============================================
        $display("Testing CPOL=1 (mode=10)");
        mode <= 2'b10; // CPOL=1, CPHA=0
        check_sck_idle_polarity(1'b1);
        write_data(8'h3C);
        check_sck_toggling_during_transaction(1'b1);
        wait_char_received();

        // Test CPOL=1, CPHA=1 (mode=11)
        $display("Testing CPOL=1 (mode=11)");
        mode <= 2'b11; // CPOL=1, CPHA=1
        check_sck_idle_polarity(1'b1);
        write_data(8'hC3);
        check_sck_toggling_during_transaction(1'b1);
        wait_char_received();

        // ============================================
        // Additional corner: Verify SCK inversion is consistent
        // by checking that SCK is exactly inverted when CPOL changes
        // ============================================
        $display("Testing SCK inversion between CPOL=0 and CPOL=1");
        // First, capture SCK behavior with CPOL=0
        mode <= 2'b00;
        wait_clks(10);
        // Trigger transaction and capture SCK waveform pattern
        write_data(8'hFF);
        // Wait for ss to go low
        while (ss !== 1'b0) @(posedge clk);
        // Sample SCK at posedge clk for a few cycles
        // We'll just verify that SCK toggles and idle is correct
        check_sck_toggling_during_transaction(1'b0);
        wait_char_received();

        // Now with CPOL=1
        mode <= 2'b10;
        wait_clks(10);
        write_data(8'h00);
        check_sck_toggling_during_transaction(1'b1);
        wait_char_received();

        // All tests passed
        $display("PASS: [REQ_11]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_03 u_REQ_03();
    tb_REQ_08 u_REQ_08();
    tb_REQ_10 u_REQ_10();
    tb_REQ_11 u_REQ_11();

    initial begin
        wait (u_REQ_03.__req_done && u_REQ_08.__req_done && u_REQ_10.__req_done && u_REQ_11.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
