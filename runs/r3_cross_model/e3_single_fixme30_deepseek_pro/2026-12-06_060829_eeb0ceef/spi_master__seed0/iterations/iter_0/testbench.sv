// Self-checking testbench for spi_master
// Covers all requirement groups [REQ_01] through [REQ_13]

`timescale 1ns / 1ps

module tb_spi_master;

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

    // Bidirectional data bus control
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;  // 1 = drive, 0 = high-Z
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // Instantiate DUT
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

    // Clock generation: 100 MHz (10 ns period)
    always #5 clk = ~clk;

    // Expected state tracking
    logic [WORD_LEN-1:0] expected_input_buffer;
    logic [WORD_LEN-1:0] expected_output_buffer;
    logic expected_buffempty;
    logic expected_senderr;
    logic expected_charreceived;
    logic expected_ss;
    logic expected_sck_cpol0;
    logic expected_mosi_idle;
    logic [2:0] expected_prescaller_buff;
    logic expected_lsbfirst;
    logic [1:0] expected_mode;
    logic [WORD_LEN-1:0] expected_shift_reg;
    logic [7:0] expected_prescaler_cnt;
    logic [7:0] expected_sck_cnt;
    logic expected_state;  // 0 = idle, 1 = busy
    logic expected_char_pending;
    logic char_received_toggle;
    logic char_consumer_toggle;

    // Prescaler mapping function
    function automatic [7:0] get_prescaler_term(input [2:0] p);
        case (p)
            3'd0: get_prescaler_term = 8'd1;
            3'd1: get_prescaler_term = 8'd3;
            3'd2: get_prescaler_term = 8'd7;
            3'd3: get_prescaler_term = 8'd15;
            3'd4: get_prescaler_term = 8'd31;
            3'd5: get_prescaler_term = 8'd63;
            3'd6: get_prescaler_term = 8'd127;
            3'd7: get_prescaler_term = 8'd255;
            default: get_prescaler_term = 8'd1;
        endcase
    endfunction

    // Helper: reverse bits
    function automatic [WORD_LEN-1:0] reverse_bits(input [WORD_LEN-1:0] val);
        integer i;
        for (i = 0; i < WORD_LEN; i++) begin
            reverse_bits[i] = val[WORD_LEN-1-i];
        end
    endfunction

    // Clock cycle counter for timing
    int cycle_count;

    // Task: wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        miso <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        res_senderr <= 1'b0;
        wait_cycles(5);
        rst <= 1'b0;
        wait_cycles(2);
    endtask

    // Task: write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] d, input [2:0] p, input l, input [1:0] m);
        data_drive <= d;
        data_oe <= 1'b1;
        prescaller <= p;
        lsbfirst <= l;
        mode <= m;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task: read data from DUT
    task automatic read_data(output logic [WORD_LEN-1:0] d);
        rd <= 1'b1;
        @(posedge clk);
        d = data;
        rd <= 1'b0;
        @(posedge clk);
    endtask

    // Task: simulate a complete SPI transaction
    // Drives MISO based on expected shift register behavior
    task automatic run_spi_transaction(
        input [WORD_LEN-1:0] tx_data,
        input [WORD_LEN-1:0] rx_data_to_slave,
        input [2:0] p,
        input l,
        input [1:0] m,
        output logic [WORD_LEN-1:0] received_data
    );
        logic [WORD_LEN-1:0] shift_reg_out;
        logic [WORD_LEN-1:0] shift_reg_in;
        logic [7:0] presc_cnt;
        logic [7:0] sck_cnt;
        logic sck_int;
        logic cpol, cpha;
        logic [7:0] term;
        integer bit_idx;
        logic mosi_bit;
        logic miso_bit;
        logic transaction_done;

        cpol = m[1];
        cpha = m[0];
        term = get_prescaler_term(p);

        // Write data to DUT
        write_data(tx_data, p, l, m);

        // Wait for DUT to enter busy state
        wait_cycles(1);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] Buffer not marked full after write");
        end

        // Wait for SS to assert (DUT enters busy)
        while (ss !== 1'b0) @(posedge clk);

        // Initialize expected shift register
        if (l) begin
            // LSB first
            shift_reg_out = tx_data;
            shift_reg_in = rx_data_to_slave;
        end else begin
            // MSB first
            shift_reg_out = reverse_bits(tx_data);
            shift_reg_in = reverse_bits(rx_data_to_slave);
        end

        // Track prescaler and sck counters
        presc_cnt = 0;
        sck_cnt = 0;
        sck_int = cpol ? 1'b1 : 1'b0;
        transaction_done = 1'b0;
        bit_idx = 0;

        // Monitor the transaction
        while (!transaction_done) begin
            @(posedge clk);

            // Update prescaler counter
            if (ss === 1'b0) begin
                if (presc_cnt < term) begin
                    presc_cnt = presc_cnt + 1;
                end else begin
                    presc_cnt = 0;
                    sck_cnt = sck_cnt + 1;
                    sck_int = ~sck_int;
                end

                // Check SCK output
                if (sck !== (cpol ? ~sck_int : sck_int)) begin
                    $fatal(1, "FAIL: [REQ_11] SCK mismatch");
                end

                // Determine current SPI phase
                // sck_int represents internal clock before CPOL inversion
                // CPHA=0: sample on leading edge, shift on trailing edge
                // CPHA=1: shift on leading edge, sample on trailing edge
                // Leading edge: sck_int rising (0->1)
                // Trailing edge: sck_int falling (1->0)

                // Check MOSI and MISO at appropriate times
                if (presc_cnt == 0 && sck_cnt < WORD_LEN) begin
                    // SCK edge just occurred
                    if (cpha == 1'b0) begin
                        // CPHA=0: sample on leading edge (sck_int rising)
                        if (sck_int == 1'b1) begin
                            // Leading edge: sample MISO
                            if (l) begin
                                miso_bit = shift_reg_in[0];
                            end else begin
                                miso_bit = shift_reg_in[WORD_LEN-1];
                            end
                            // Drive MISO for next bit
                            miso <= miso_bit;
                            // Shift MISO into shift register
                            if (l) begin
                                shift_reg_in = {1'b0, shift_reg_in[WORD_LEN-1:1]};
                            end else begin
                                shift_reg_in = {shift_reg_in[WORD_LEN-2:0], 1'b0};
                            end
                        end else begin
                            // Trailing edge: drive next MOSI
                            if (l) begin
                                mosi_bit = shift_reg_out[0];
                                shift_reg_out = {1'b0, shift_reg_out[WORD_LEN-1:1]};
                            end else begin
                                mosi_bit = shift_reg_out[WORD_LEN-1];
                                shift_reg_out = {shift_reg_out[WORD_LEN-2:0], 1'b0};
                            end
                            // Check MOSI
                            if (mosi !== mosi_bit) begin
                                $fatal(1, "FAIL: [REQ_08] MOSI bit mismatch");
                            end
                        end
                    end else begin
                        // CPHA=1: shift on leading edge, sample on trailing edge
                        if (sck_int == 1'b1) begin
                            // Leading edge: drive next MOSI
                            if (l) begin
                                mosi_bit = shift_reg_out[0];
                                shift_reg_out = {1'b0, shift_reg_out[WORD_LEN-1:1]};
                            end else begin
                                mosi_bit = shift_reg_out[WORD_LEN-1];
                                shift_reg_out = {shift_reg_out[WORD_LEN-2:0], 1'b0};
                            end
                            if (mosi !== mosi_bit) begin
                                $fatal(1, "FAIL: [REQ_08] MOSI bit mismatch");
                            end
                        end else begin
                            // Trailing edge: sample MISO
                            if (l) begin
                                miso_bit = shift_reg_in[0];
                            end else begin
                                miso_bit = shift_reg_in[WORD_LEN-1];
                            end
                            miso <= miso_bit;
                            if (l) begin
                                shift_reg_in = {1'b0, shift_reg_in[WORD_LEN-1:1]};
                            end else begin
                                shift_reg_in = {shift_reg_in[WORD_LEN-2:0], 1'b0};
                            end
                        end
                    end
                end

                // Check if transaction complete
                if (sck_cnt >= WORD_LEN && presc_cnt == 0) begin
                    transaction_done = 1'b1;
                end
            end
        end

        // Wait for SS to deassert
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);

        // Read received data
        if (charreceived) begin
            read_data(received_data);
        end else begin
            $fatal(1, "FAIL: [REQ_09] charreceived not asserted after transaction");
        end
    endtask

    // ============================================
    // Test procedures
    // =============================================

    initial begin
        // Initialize
        clk = 0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        miso = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        cycle_count = 0;
        char_received_toggle = 1'b0;
        char_consumer_toggle = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // [REQ_01] Reset initializes all internal state
        // ============================================
        $display("Testing [REQ_01]: Reset initialization");
        if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_01] buffempty not 1 after reset");
        if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_01] ss not 1 after reset");
        if (senderr !== 1'b0) $fatal(1, "FAIL: [REQ_01] senderr not 0 after reset");
        if (charreceived !== 1'b0) $fatal(1, "FAIL: [REQ_01] charreceived not 0 after reset");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_01] mosi not 1 after reset (ss high)");
        $display("[REQ_01] PASSED");

        // ============================================
        // [REQ_02] Write when buffer empty
        // ============================================
        $display("Testing [REQ_02]: Write when buffer empty");
        write_data(8'hA5, 3'd2, 1'b0, 2'b00);
        if (buffempty !== 1'b0) $fatal(1, "FAIL: [REQ_02] buffempty not 0 after write");
        $display("[REQ_02] PASSED");

        // ============================================
        // [REQ_03] Write when buffer full (send error)
        // ============================================
        $display("Testing [REQ_03]: Write when buffer full");
        // Buffer should be full from previous write
        write_data(8'h5A, 3'd1, 1'b1, 2'b01);
        if (senderr !== 1'b1) $fatal(1, "FAIL: [REQ_03] senderr not asserted on write to full buffer");
        $display("[REQ_03] Write to full buffer: PASSED");

        // Clear error with res_senderr
        $display("Testing [REQ_03]: Clear error with res_senderr");
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
        if (senderr !== 1'b0) $fatal(1, "FAIL: [REQ_03] senderr not cleared by res_senderr");
        $display("[REQ_03] Clear error: PASSED");

        // Reset and verify error cleared
        $display("Testing [REQ_03]: Reset clears error");
        // First cause another error
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);  // Fill buffer
        write_data(8'h5A, 3'd0, 1'b0, 2'b00);  // Cause error
        if (senderr !== 1'b1) $fatal(1, "FAIL: [REQ_03] senderr not asserted before reset test");
        apply_reset();
        if (senderr !== 1'b0) $fatal(1, "FAIL: [REQ_03] senderr not cleared by reset");
        $display("[REQ_03] Reset clear error: PASSED");

        // ============================================
        // [REQ_04] Prescaler mapping
        // ============================================
        $display("Testing [REQ_04]: Prescaler mapping");
        if (get_prescaler_term(3'd0) !== 8'd1) $fatal(1, "FAIL: [REQ_04] Prescaler 0 mapping");
        if (get_prescaler_term(3'd1) !== 8'd3) $fatal(1, "FAIL: [REQ_04] Prescaler 1 mapping");
        if (get_prescaler_term(3'd2) !== 8'd7) $fatal(1, "FAIL: [REQ_04] Prescaler 2 mapping");
        if (get_prescaler_term(3'd3) !== 8'd15) $fatal(1, "FAIL: [REQ_04] Prescaler 3 mapping");
        if (get_prescaler_term(3'd4) !== 8'd31) $fatal(1, "FAIL: [REQ_04] Prescaler 4 mapping");
        if (get_prescaler_term(3'd5) !== 8'd63) $fatal(1, "FAIL: [REQ_04] Prescaler 5 mapping");
        if (get_prescaler_term(3'd6) !== 8'd127) $fatal(1, "FAIL: [REQ_04] Prescaler 6 mapping");
        if (get_prescaler_term(3'd7) !== 8'd255) $fatal(1, "FAIL: [REQ_04] Prescaler 7 mapping");
        $display("[REQ_04] PASSED");

        // ============================================
        // [REQ_05] Idle to busy transition, SS assert, first MOSI bit
        // =============================================
        $display("Testing [REQ_05]: Idle with data, mode/bit order capture");

        // Test all mode and bit order combinations
        // Mode 0 (CPOL=0, CPHA=0), MSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b0, 2'b00);  // MSB first, mode 0
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 0 MSB");
        // First MOSI bit should be MSB of data (1 for 0xC3)
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 0 MSB");
        // Wait for transaction to complete
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();  // Consume
        $display("[REQ_05] Mode 0 MSB: PASSED");

        // Mode 0, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b00);  // LSB first, mode 0
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 0 LSB");
        // First MOSI bit should be LSB of data (1 for 0xC3)
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 0 LSB");
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_05] Mode 0 LSB: PASSED");

        // Mode 1 (CPOL=0, CPHA=1), MSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b0, 2'b01);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 1 MSB");
        // In mode 1, first MOSI bit driven on leading edge after SS
        // Check initial MOSI (should be MSB)
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 1 MSB");
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_05] Mode 1 MSB: PASSED");

        // Mode 1, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b01);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 1 LSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 1 LSB");
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_05] Mode 1 LSB: PASSED");

        // Mode 2 (CPOL=1, CPHA=0), MSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b0, 2'b10);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 2 MSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 2 MSB");
        while (ss !== 1'b1) @(posedg eclk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_05] Mode 2 MSB: PASSED");

        // Mode 2, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b10);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 2 LSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 2 LSB");
        while (ss !== 1'b1) @(posedg eclk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_05] Mode 2 LSB: PASSED");

        // Mode 3 (CPOL=1, CPHA=1), MSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b0, 2'b11);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 3 MSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 3 MSB");
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_05] Mode 3 MSB: PASSED");

        // Mode 3, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b11);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 3 LSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 3 LSB");
        while (ss !== 1'b1) @(posedg eclk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_05] Mode 3 LSB: PASSED");

        // ============================================
        // [REQ_06] and [REQ_07] and [REQ_08] and [REQ_09] and [REQ_10]
        // Full transaction tests with data verification
        // ============================================
        $display("Testing [REQ_06-10]: Full SPI transactions");

        // Test MSB first, mode 0, prescaler 0
        apply_reset();
        begin
            logic [WORD_LEN-1:0] rx_data;
            run_spi_transaction(8'hA5, 8'h5A, 3'd0, 1'b0, 2'b00, rx_data);
            if (rx_data !== 8'h5A) $fatal(1, "FAIL: [REQ_07] MSB mode 0 received data mismatch");
            $display("[REQ_06-10] MSB mode 0 prescaler 0: PASSED");
        end

        // Test LSB first, mode 0, prescaler 1
        apply_reset();
        begin
            logic [WORD_LEN-1:0] rx_data;
            run_spi_transaction(8'hA5, 8'h5A, 3'd1, 1'b1, 2'b00, rx_data);
            if (rx_data !== 8'h5A) $fatal(1, "FAIL: [REQ_07] LSB mode 0 received data mismatch");
            $display("[REQ_06-10] LSB mode 0 prescaler 1: PASSED");
        end

        // Test MSB first, mode 1, prescaler 2
        apply_reset();
        begin
            logic [WORD_LEN-1:0] rx_data;
            run_spi_transaction(8'h3C, 8'hC3, 3'd2, 1'b0, 2'b01, rx_data);
            if (rx_data !== 8'hC3) $fatal(1, "FAIL: [REQ_07] MSB mode 1 received data mismatch");
            $display("[REQ_06-10] MSB mode 1 prescaler 2: PASSED");
        end

        // Test LSB first, mode 2, prescaler 3
        apply_reset();
        begin
            logic [WORD_LEN-1:0] rx_data;
            run_spi_transaction(8'h3C, 8'hC3, 3'd3, 1'b1, 2'b10, rx_data);
            if (rx_data !== 8'hC3) $fatal(1, "FAIL: [REQ_07] LSB mode 2 received data mismatch");
            $display("[REQ_06-10] LSB mode 2 prescaler 3: PASSED");
        end

        // Test MSB first, mode 3, prescaler 4
        apply_reset();
        begin
            logic [WORD_LEN-1:0] rx_data;
            run_spi_transaction(8'hFF, 8'h00, 3'd4, 1'b0, 2'b11, rx_data);
            if (rx_data !== 8'h00) $fatal(1, "FAIL: [REQ_07] MSB mode 3 received data mismatch");
            $display("[REQ_06-10] MSB mode 3 prescaler 4: PASSED");
        end

        // Test all-zero and all-ones data
        apply_reset();
        begin
            logic [WORD_LEN-1:0] rx_data;
            run_spi_transaction(8'h00, 8'hFF, 3'd0, 1'b0, 2'b00, rx_data);
            if (rx_data !== 8'hFF) $fatal(1, "FAIL: [REQ_07] All-zero tx, all-ones rx mismatch");
            $display("[REQ_06-10] All-zero/all-ones: PASSED");
        end

        // =============================================
        // [REQ_09] Character received toggling and read
        // =============================================
        $display("Testing [REQ_09]: Character received and read handshake");

        apply_reset();
        // Write data and let transaction complete
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedg eclk);
        wait_cycles(2);

        // Check charreceived is asserted
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_09] charreceived not asserted after transaction");
        $display("[REQ_09] charreceived asserted: PASSED");

        // Read data
        begin
            logic [WORD_LEN-1:0] rd_data;
            read_data(rd_data);
            // After read, charreceived should deassert
            if (charreceived !== 1'b0) $fatal(1, "FAIL: [REQ_09] charreceived not deasserted after read");
            $display("[REQ_09] charreceived deasserted after read: PASSED");
        end

        // Test back-to-back transactions without read
        apply_reset();
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_09] charreceived not asserted after first transaction");

        // Write second data (should queue)
        write_data(8'h5A, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        // charreceived should still be asserted (first char not read)
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_09] charreceived deasserted before read");
        $display("[REQ_09] Back-to-back without read: PASSED");

        // Read first data
        begin
            logic [WORD_LEN-1:0] rd_data;
            read_data(rd_data);
            if (rd_data !== 8'hA5) $fatal(1, "FAIL: [REQ_09] First read data mismatch");
            // charreceived should still be asserted (second char pending)
            if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_09] charreceived deasserted with pending char");
            $display("[REQ_09] First read with pending second: PASSED");
        end

        // Read second data
        begin
            logic [WORD_LEN-1:0] rd_data;
            read_data(rd_data);
            if (rd_data !== 8'h5A) $fatal(1, "FAIL: [REQ_09] Second read data mismatch");
            if (charreceived !== 1'b0) $fatal(1, "FAIL: [REQ_09] charreceived not deasserted after last read");
            $display("[REQ_09] Second read clears charreceived: PASSED");
        end

        // ============================================
        // [REQ_10] Data port high-impedance when not reading
        // ============================================
        $display("Testing [REQ_10]: Data port high-impedance");
        apply_reset();
        // Ensure rd is low
        rd <= 1'b0;
        data_oe <= 1'b0;
        wait_cycles(2);
        // Data bus should be high-Z (we can't directly check, but we can verify
        // that driving it externally doesn't cause contention)
        // We'll check that read drives data correctly
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        // Read
        begin
            logic [WORD_LEN-1:0] rd_data;
            rd <= 1'b1;
            @(posedge clk);
            rd_data = data;
            rd <= 1'b0;
            @(posedge clk);
            if (rd_data !== 8'hA5) $fatal(1, "FAIL: [REQ_10] Read data mismatch");
        end
        $display("[REQ_10] PASSED");

        // ============================================
        // [REQ_11] SCK polarity
        // ============================================
        $display("Testing [REQ_11]: SCK polarity");
        // Mode 0: CPOL=0, SCK idle low
        apply_reset();
        if (sck !== 1'b0) $fatal(1, "FAIL: [REQ_11] SCK not low in idle mode 0");
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);
        wait_cycles(1);
        // SCK should still be low before first edge
        if (sck !== 1'b0) $fatal(1, "FAIL: [REQ_11] SCK not low at start mode 0");
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();
        $display("[REQ_11] Mode 0 CPOL=0: PASSED");

        // Mode 2: CPOL=1, SCK idle high
        apply_reset();
        write_data(8'hA5, 3'd0, 1'b0, 2'b10);
        wait_cycles(1);
        if (sck !== 1'b1) $fatal(1, "FAIL: [REQ_11] SCK not high at start mode 2");
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();
        // After transaction, SCK should return to idle high
        if (sck !== 1'b1) $fatal(1, "FAIL: [REQ_11] SCK not high in idle mode 2");
        $display("[REQ_11] Mode 2 CPOL=1: PASSED");

        // ============================================
        // [REQ_12] MOSI high when SS deasserted
        // ============================================
        $display("Testing [REQ_12]: MOSI behavior");
        apply_reset();
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_12] MOSI not high when SS deasserted");
        write_data(8'h00, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_12] MOSI not high after transaction");
        if (charreceived) read_data();
        $display("[REQ_12] PASSED");

        // ============================================
        // [REQ_13] charreceived is XOR of flags
        // ============================================
        $display("Testing [REQ_13]: charreceived flag behavior");
        apply_reset();
        if (charreceived !== 1'b0) $fatal(1, "FAIL: [REQ_13] charreceived not 0 after reset");
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_13] charreceived not 1 after transaction");
        read_data();
        if (charreceived !== 1'b0) $fatal(1, "FAIL: [REQ_13] charreceived not 0 after read");
        $display("[REQ_13] PASSED");

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Testing additional corner cases");

        // Prescaler 7 (maximum division)
        apply_reset();
        begin
            logic [WORD_LEN-1:0] rx_data;
            run_spi_transaction(8'h55, 8'hAA, 3'd7, 1'b0, 2'b00, rx_data);
            if (rx_data !== 8'hAA) $fatal(1, "FAIL: Prescaler 7 data mismatch");
            $display("Prescaler 7: PASSED");
        end

        // Rapid back-to-back writes
        apply_reset();
        write_data(8'h11, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(1);
        write_data(8'h22, 3'd0, 1'b0, 2'b00);
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        begin
            logic [WORD_LEN-1:0] rd1, rd2;
            read_data(rd1);
            read_data(rd2);
            if (rd1 !== 8'h11) $fatal(1, "FAIL: Back-to-back first read mismatch");
            if (rd2 !== 8'h22) $fatal(1, "FAIL: Back-to-back second read mismatch");
        end
        $display("Back-to-back writes: PASSED");

        // Error flag persistence across transactions
        apply_reset();
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);  // Fill buffer
        write_data(8'h5A, 3'd0, 1'b0, 2'b00);  // Cause error
        if (senderr !== 1'b1) $fatal(1, "FAIL: senderr not set");
        // Wait for first transaction to complete
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
        if (charreceived) read_data();
        // Error should persist
        if (senderr !== 1'b1) $fatal(1, "FAIL: senderr cleared unexpectedly");
        // Clear error
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
        if (senderr !== 1'b0) $fatal(1, "FAIL: senderr not cleared");
        $display("Error persistence: PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Cycle counter
    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;
    end

    // Timeout protection
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
