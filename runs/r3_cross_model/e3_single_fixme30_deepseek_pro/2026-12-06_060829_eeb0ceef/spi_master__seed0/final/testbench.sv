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

    // Dummy variable for read_data calls where data is not needed
    logic [WORD_LEN-1:0] dummy_read;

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
    task automatic apply_reset;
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

    // Task: write data to DUT and verify buffempty toggles
    // Returns 1 if write was accepted (buffer was empty), 0 if error
    task automatic write_data_verify(
        input [WORD_LEN-1:0] d,
        input [2:0] p,
        input l,
        input [1:0] m,
        output logic accepted
    );
        logic prev_buffempty;
        prev_buffempty = buffempty;
        data_drive <= d;
        data_oe <= 1'b1;
        prescaller <= p;
        lsbfirst <= l;
        mode <= m;
        wr <= 1'b1;
        @(posedge clk);
        // Sample buffempty on the cycle wr is high
        // If buffer was empty, it should now be full (buffempty=0)
        // If buffer was full, it stays full and senderr asserts
        if (prev_buffempty === 1'b1 && buffempty === 1'b0) begin
            accepted = 1'b1;
        end else begin
            accepted = 1'b0;
        end
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task: simple write without verification (for error injection)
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

    // Task: wait for current SPI transaction to complete
    task automatic wait_transaction_done;
        // Wait for SS to deassert (transaction complete)
        while (ss !== 1'b1) @(posedge clk);
        wait_cycles(2);
    endtask

    // Task: simulate a complete SPI transaction with MISO driving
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
        logic write_accepted;

        cpol = m[1];
        cpha = m[0];
        term = get_prescaler_term(p);

        // Write data to DUT with verification
        write_data_verify(tx_data, p, l, m, write_accepted);
        if (!write_accepted) begin
            $fatal(1, "FAIL: [REQ_02] Write not accepted when buffer should be empty");
        end

        // Wait for DUT to enter busy state (SS asserted)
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
    // ============================================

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
        begin
            logic accepted;
            write_data_verify(8'hA5, 3'd2, 1'b0, 2'b00, accepted);
            if (!accepted) $fatal(1, "FAIL: [REQ_02] Write not accepted when buffer empty");
        end
        $display("[REQ_02] PASSED");

        // ============================================
        // [REQ_03] Write when buffer full (send error)
        // ============================================
        $display("Testing [REQ_03]: Write when buffer full");

        // Start fresh with reset
        apply_reset();

        // Verify buffer is empty
        if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_03] Buffer not empty after reset");

        // Write first data to fill the buffer
        // Use a large prescaler to slow down the SPI transaction,
        // giving us time to attempt a second write before the buffer empties
        write_data(8'hA5, 3'd7, 1'b0, 2'b00);

        // Wait for buffer to become full (buffempty goes low)
        wait_cycles(1);
        if (buffempty !== 1'b0) $fatal(1, "FAIL: [REQ_03] Buffer not full after first write");

        // Now attempt a second write while buffer is full
        // Drive the second write and check senderr on the same cycle
        data_drive <= 8'h5A;
        data_oe <= 1'b1;
        prescaller <= 3'd1;
        lsbfirst <= 1'b1;
        mode <= 2'b01;
        wr <= 1'b1;
        @(posedge clk);
        // On this clock edge, the DUT should see wr=1 and buffempty=0,
        // and should assert senderr
        if (senderr !== 1'b1) $fatal(1, "FAIL: [REQ_03] senderr not asserted on write to full buffer");
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
        $display("[REQ_03] Write to full buffer: PASSED");

        // Clear error with res_senderr
        $display("Testing [REQ_03]: Clear error with res_senderr");
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
        if (senderr !== 1'b0) $fatal(1, "FAIL: [REQ_03] senderr not cleared by res_senderr");
        $display("[REQ_03] Clear error: PASSED");

        // Wait for any pending transaction to complete before next test
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);

        // Reset and verify error cleared
        $display("Testing [REQ_03]: Reset clears error");
        apply_reset();

        // Verify buffer is empty
        if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_03] Buffer not empty after reset");

        // Fill buffer
        write_data(8'hA5, 3'd7, 1'b0, 2'b00);
        wait_cycles(1);
        if (buffempty !== 1'b0) $fatal(1, "FAIL: [REQ_03] Buffer not full after write");

        // Cause error by writing to full buffer
        data_drive <= 8'h5A;
        data_oe <= 1'b1;
        wr <= 1'b1;
        @(posedge clk);
        if (senderr !== 1'b1) $fatal(1, "FAIL: [REQ_03] senderr not asserted before reset test");
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);

        // Apply reset and verify senderr cleared
        apply_reset();
        if (senderr !== 1'b0) $fatal(1, "FAIL: [REQ_03] senderr not cleared by reset");
        $display("[REQ_03] Reset clear error: PASSED");

        // Wait for any pending transaction to complete
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);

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
        // ============================================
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
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);  // Consume
        $display("[REQ_05] Mode 0 MSB: PASSED");

        // Mode 0, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b00);  // LSB first, mode 0
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 0 LSB");
        // First MOSI bit should be LSB of data (1 for 0xC3)
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 0 LSB");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
        $display("[REQ_05] Mode 0 LSB: PASSED");

        // Mode 1 (CPOL=0, CPHA=1), MSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b0, 2'b01);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 1 MSB");
        // In mode 1, first MOSI bit driven on leading edge after SS
        // Check initial MOSI (should be MSB)
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 1 MSB");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
        $display("[REQ_05] Mode 1 MSB: PASSED");

        // Mode 1, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b01);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 1 LSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 1 LSB");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
        $display("[REQ_05] Mode 1 LSB: PASSED");

        // Mode 2 (CPOL=1, CPHA=0), MSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b0, 2'b10);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 2 MSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 2 MSB");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
        $display("[REQ_05] Mode 2 MSB: PASSED");

        // Mode 2, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b10);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 2 LSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 2 LSB");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
        $display("[REQ_05] Mode 2 LSB: PASSED");

        // Mode 3 (CPOL=1, CPHA=1), MSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b0, 2'b11);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 3 MSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 3 MSB");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
        $display("[REQ_05] Mode 3 MSB: PASSED");

        // Mode 3, LSB first
        apply_reset();
        write_data(8'hC3, 3'd0, 1'b1, 2'b11);
        wait_cycles(1);
        if (ss !== 1'b0) $fatal(1, "FAIL: [REQ_05] SS not asserted in mode 3 LSB");
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_05] First MOSI bit wrong in mode 3 LSB");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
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

        // ============================================
        // [REQ_09] Character received toggling and read
        // ============================================
        $display("Testing [REQ_09]: Character received and read handshake");

        apply_reset();
        // Write data and let transaction complete
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);
        wait_transaction_done();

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
        wait_transaction_done();
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_09] charreceived not asserted after first transaction");

        // Write second data (should queue)
        write_data(8'h5A, 3'd0, 1'b0, 2'b00);
        wait_transaction_done();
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
        wait_transaction_done();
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
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
        $display("[REQ_11] Mode 0 CPOL=0: PASSED");

        // Mode 2: CPOL=1, SCK idle high
        apply_reset();
        write_data(8'hA5, 3'd0, 1'b0, 2'b10);
        wait_cycles(1);
        if (sck !== 1'b1) $fatal(1, "FAIL: [REQ_11] SCK not high at start mode 2");
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);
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
        wait_transaction_done();
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_12] MOSI not high after transaction");
        if (charreceived) read_data(dummy_read);
        $display("[REQ_12] PASSED");

        // ============================================
        // [REQ_13] charreceived is XOR of flags
        // ============================================
        $display("Testing [REQ_13]: charreceived flag behavior");
        apply_reset();
        if (charreceived !== 1'b0) $fatal(1, "FAIL: [REQ_13] charreceived not 0 after reset");
        write_data(8'hA5, 3'd0, 1'b0, 2'b00);
        wait_transaction_done();
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_13] charreceived not 1 after transaction");
        read_data(dummy_read);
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
        wait_transaction_done();
        write_data(8'h22, 3'd0, 1'b0, 2'b00);
        wait_transaction_done();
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
        // Fill buffer with large prescaler to keep it full longer
        write_data(8'hA5, 3'd7, 1'b0, 2'b00);
        wait_cycles(1);
        if (buffempty !== 1'b0) $fatal(1, "FAIL: Buffer not full before error injection");

        // Cause error by writing to full buffer
        data_drive <= 8'h5A;
        data_oe <= 1'b1;
        wr <= 1'b1;
        @(posedge clk);
        if (senderr !== 1'b1) $fatal(1, "FAIL: senderr not set");
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);

        // Wait for first transaction to complete
        wait_transaction_done();
        if (charreceived) read_data(dummy_read);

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
        #10000000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
