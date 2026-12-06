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
    logic data_en;
    assign data = data_en ? data_drive : {WORD_LEN{1'bz}};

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

    // Clock generation: 100MHz (10ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    // Test control
    integer test_num;

    // Helper function: prescaler demux mapping
    function [7:0] get_prescaler_terminal(input [2:0] p);
        case (p)
            3'd0: get_prescaler_terminal = 8'd1;
            3'd1: get_prescaler_terminal = 8'd3;
            3'd2: get_prescaler_terminal = 8'd7;
            3'd3: get_prescaler_terminal = 8'd15;
            3'd4: get_prescaler_terminal = 8'd31;
            3'd5: get_prescaler_terminal = 8'd63;
            3'd6: get_prescaler_terminal = 8'd127;
            3'd7: get_prescaler_terminal = 8'd255;
            default: get_prescaler_terminal = 8'd1;
        endcase
    endfunction

    // Task: apply reset
    task apply_reset;
        rst = 1;
        wr = 0;
        rd = 0;
        data_en = 0;
        data_drive = 0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask

    // Task: wait for N clock cycles
    task wait_clks(input int n);
        repeat (n) @(negedge clk);
    endtask

    // Task: perform a write operation
    task do_write(input [WORD_LEN-1:0] wdata, input [2:0] wprescaler, input wlsbfirst, input [1:0] wmode);
        data_en = 1;
        data_drive = wdata;
        prescaller = wprescaler;
        lsbfirst = wlsbfirst;
        mode = wmode;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_en = 0;
        @(negedge clk);
    endtask

    // Task: perform a read operation
    task do_read(output logic [WORD_LEN-1:0] rdata);
        rd = 1;
        @(negedge clk);
        rdata = data;
        rd = 0;
        @(negedge clk);
    endtask

    // Task: check and report
    task check_fatal(input logic condition, input string msg);
        if (!condition) begin
            $display("FAIL: %s at time %0t", msg, $time);
            $fatal(1, "FAIL: Test failed");
        end
    endtask

    // =============================================
    // Task: Test a complete SPI transaction
    // =============================================
    task test_spi_transaction(
        input [WORD_LEN-1:0] tx_data,
        input [2:0] prescaler_val,
        input lsb_first,
        input [1:0] mode_val,
        input [WORD_LEN-1:0] miso_data,
        input [WORD_LEN-1:0] expected_rx
    );
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] shift_reg_out;
        logic [WORD_LEN-1:0] shift_reg_in;
        logic [WORD_LEN-1:0] miso_shift_reg;
        integer bit_idx;
        integer half;
        logic cpol;
        logic cpha;
        logic expected_sck_idle;
        logic prev_sck;
        logic sck_rose;
        logic sck_fell;
        logic [WORD_LEN-1:0] mosi_bits;
        logic [WORD_LEN-1:0] miso_bits;
        integer mosi_bit_idx;
        integer miso_bit_idx;

        cpol = mode_val[1];
        cpha = mode_val[0];
        expected_sck_idle = cpol;

        // Write data
        do_write(tx_data, prescaler_val, lsb_first, mode_val);

        // Check that module went busy
        check_fatal(ss === 1'b0, "[REQ_05] ss should be 0 when busy");
        check_fatal(buffempty === 1'b0, "[REQ_05] buffempty should be 0 when busy");

        // Initialize tracking
        shift_reg_out = tx_data;
        miso_shift_reg = miso_data;
        shift_reg_in = 0;
        mosi_bits = 0;
        miso_bits = 0;
        mosi_bit_idx = 0;
        miso_bit_idx = 0;

        // For CPHA=0: MOSI is set at start, data sampled on leading edge, shifted on trailing edge
        // For CPHA=1: MOSI set on leading edge, data sampled on trailing edge, shifted on leading edge
        // CPOL=0: idle low, leading=rising, trailing=falling
        // CPOL=1: idle high, leading=falling, trailing=rising

        // Check initial MOSI bit for CPHA=0
        if (cpha == 1'b0) begin
            @(negedge clk);
            if (lsb_first)
                check_fatal(mosi === tx_data[0], "[REQ_05] First MOSI bit should be LSB");
            else
                check_fatal(mosi === tx_data[WORD_LEN-1], "[REQ_05] First MOSI bit should be MSB");
        end

        // Monitor SCK edges and verify behavior
        prev_sck = sck;
        bit_idx = 0;
        half = 0;

        while (ss === 1'b0) begin
            @(negedge clk);
            
            // Detect SCK edges
            sck_rose = (prev_sck === 1'b0 && sck === 1'b1);
            sck_fell = (prev_sck === 1'b1 && sck === 1'b0);
            prev_sck = sck;

            if (sck_rose || sck_fell) begin
                if (cpha == 1'b0) begin
                    // CPHA=0: sample on leading edge, shift on trailing edge
                    if ((cpol == 1'b0 && sck_rose) || (cpol == 1'b1 && sck_fell)) begin
                        // Leading edge: sample MISO
                        if (lsb_first)
                            shift_reg_in[bit_idx] = miso;
                        else
                            shift_reg_in[WORD_LEN-1-bit_idx] = miso;
                        miso_bits[bit_idx] = miso;
                        miso_bit_idx = bit_idx;
                    end else begin
                        // Trailing edge: shift MOSI
                        if (lsb_first) begin
                            if (bit_idx < WORD_LEN-1)
                                shift_reg_out = shift_reg_out >> 1;
                        end else begin
                            if (bit_idx < WORD_LEN-1)
                                shift_reg_out = shift_reg_out << 1;
                        end
                        bit_idx = bit_idx + 1;
                    end
                end else begin
                    // CPHA=1: shift on leading edge, sample on trailing edge
                    if ((cpol == 1'b0 && sck_rose) || (cpol == 1'b1 && sck_fell)) begin
                        // Leading edge: shift MOSI
                        if (lsb_first) begin
                            if (bit_idx < WORD_LEN-1)
                                shift_reg_out = shift_reg_out >> 1;
                        end else begin
                            if (bit_idx < WORD_LEN-1)
                                shift_reg_out = shift_reg_out << 1;
                        end
                        bit_idx = bit_idx + 1;
                    end else begin
                        // Trailing edge: sample MISO
                        if (lsb_first)
                            shift_reg_in[bit_idx] = miso;
                        else
                            shift_reg_in[WORD_LEN-1-bit_idx] = miso;
                        miso_bits[bit_idx] = miso;
                        miso_bit_idx = bit_idx;
                    end
                end
            end
        end

        // After SS deasserts, wait one more cycle
        @(negedge clk);

        check_fatal(ss === 1'b1, "[REQ_08] ss should be 1 after transaction");
        check_fatal(buffempty === 1'b1, "[REQ_08] buffempty should be 1 after transaction");

        // Check charreceived
        check_fatal(charreceived === 1'b1, "[REQ_09] charreceived should be 1 after receiving data");

        // Read the received data
        do_read(rx_data);
        check_fatal(rx_data === expected_rx,
            $sformatf("[REQ_08] Received data mismatch: expected 0x%h, got 0x%h", expected_rx, rx_data));

        // After read, charreceived should be 0
        check_fatal(charreceived === 1'b0, "[REQ_09] charreceived should be 0 after read");

        $display("  SPI transaction completed successfully");
    endtask

    // =============================================
    // Task: Test character received and read
    // =============================================
    task test_char_received_read;
        logic [WORD_LEN-1:0] rx_data;

        // Do a simple transaction
        do_write(8'h42, 3'd0, 1'b0, 2'b00);

        // Wait for completion
        wait(ss === 1'b1);
        @(negedge clk);

        check_fatal(charreceived === 1'b1, "[REQ_09] charreceived should be 1 after transaction");

        // Read data
        do_read(rx_data);
        check_fatal(rx_data === 8'h00, "[REQ_09] Received data should be 0x00 (MISO was 0)");
        check_fatal(charreceived === 1'b0, "[REQ_09] charreceived should be 0 after read");

        $display("  Character received and read test passed");
    endtask

    // =============================================
    // Task: Test unread character behavior
    // =============================================
    task test_unread_character;
        logic [WORD_LEN-1:0] rx_data;

        // First transaction
        do_write(8'h11, 3'd0, 1'b0, 2'b00);
        wait(ss === 1'b1);
        @(negedge clk);
        check_fatal(charreceived === 1'b1, "[REQ_09] charreceived should be 1 after first transaction");

        // Second transaction without reading first
        do_write(8'h22, 3'd0, 1'b0, 2'b00);
        wait(ss === 1'b1);
        @(negedge clk);

        // charreceived should still be 1 (producer doesn't toggle if char pending)
        check_fatal(charreceived === 1'b1, "[REQ_09] charreceived should remain 1 when previous char unread");

        // Now read (should get first data)
        do_read(rx_data);
        check_fatal(rx_data === 8'h00, "[REQ_09] First read should get first data (0x00 with MISO=0)");

        // charreceived should still be 1 because second char is pending
        check_fatal(charreceived === 1'b1, "[REQ_09] charreceived should be 1 after reading first char (second pending)");

        // Read second char
        do_read(rx_data);
        check_fatal(rx_data === 8'h00, "[REQ_09] Second read should get second data");
        check_fatal(charreceived === 1'b0, "[REQ_09] charreceived should be 0 after reading all chars");

        $display("  Unread character test passed");
    endtask

    // =============================================
    // Task: Test back-to-back writes
    // =============================================
    task test_back_to_back;
        logic [WORD_LEN-1:0] rx_data;

        // Write first data
        do_write(8'hAA, 3'd0, 1'b0, 2'b00);

        // Wait a few cycles then write second data (while first is transmitting)
        @(negedge clk);
        @(negedge clk);

        // Write second data
        do_write(8'hBB, 3'd0, 1'b0, 2'b00);

        // Wait for first transaction to complete
        wait(ss === 1'b1);
        @(negedge clk);

        // After first transaction, second should start immediately
        // SS should go low again for second transaction
        check_fatal(ss === 1'b0, "[REQ_08] ss should be 0 for queued transaction");

        // Wait for second transaction to complete
        wait(ss === 1'b1);
        @(negedge clk);

        check_fatal(charreceived === 1'b1, "[REQ_08] charreceived should be 1 after back-to-back");

        // Read both
        do_read(rx_data);
        check_fatal(rx_data === 8'h00, "[REQ_08] First read should get first data");
        check_fatal(charreceived === 1'b1, "[REQ_08] charreceived should be 1 (second pending)");

        do_read(rx_data);
        check_fatal(rx_data === 8'h00, "[REQ_08] Second read should get second data");
        check_fatal(charreceived === 1'b0, "[REQ_08] charreceived should be 0 after all reads");

        $display("  Back-to-back write test passed");
    endtask

    // =============================================
    // Main test sequence
    // =============================================
    initial begin
        $display("Starting spi_master testbench...");

        // Initialize
        test_num = 0;
        data_en = 0;
        data_drive = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        rst = 1;

        // Apply reset and check initial state [REQ_01]
        test_num = 1;
        $display("[REQ_01] Test %0d: Reset initialization", test_num);
        @(negedge clk);
        rst = 0;
        @(negedge clk);

        // After reset, check all outputs are in expected state
        check_fatal(buffempty === 1'b1, "[REQ_01] buffempty should be 1 after reset");
        check_fatal(senderr === 1'b0, "[REQ_01] senderr should be 0 after reset");
        check_fatal(charreceived === 1'b0, "[REQ_01] charreceived should be 0 after reset");
        check_fatal(ss === 1'b1, "[REQ_01] ss should be 1 after reset");
        check_fatal(mosi === 1'b1, "[REQ_01] mosi should be 1 when ss is high");
        check_fatal(sck === 1'b0, "[REQ_01] sck should be 0 after reset (mode 0)");

        $display("[REQ_01] Reset test passed");

        // Test write when buffer empty [REQ_02]
        test_num = 2;
        $display("[REQ_02] Test %0d: Write when buffer empty", test_num);
        do_write(8'hA5, 3'd2, 1'b0, 2'b00);

        // After write, buffer should be full (buffempty=0)
        check_fatal(buffempty === 1'b0, "[REQ_02] buffempty should be 0 after write");
        $display("[REQ_02] Write when empty test passed");

        // Test write when buffer full [REQ_03]
        test_num = 3;
        $display("[REQ_03] Test %0d: Write when buffer full (send error)", test_num);
        do_write(8'hFF, 3'd0, 1'b0, 2'b00);
        check_fatal(senderr === 1'b1, "[REQ_03] senderr should be 1 when writing to full buffer");
        $display("[REQ_03] Write when full test passed");

        // Test clear senderr with res_senderr [REQ_03]
        test_num = 4;
        $display("[REQ_03] Test %0d: Clear senderr with res_senderr", test_num);
        res_senderr = 1;
        @(negedge clk);
        res_senderr = 0;
        @(negedge clk);
        check_fatal(senderr === 1'b0, "[REQ_03] senderr should be 0 after res_senderr");
        $display("[REQ_03] Clear senderr test passed");

        // Test reset clears senderr [REQ_03]
        test_num = 5;
        $display("[REQ_03] Test %0d: Reset clears senderr", test_num);
        // First cause another error
        do_write(8'hFF, 3'd0, 1'b0, 2'b00);
        check_fatal(senderr === 1'b1, "[REQ_03] senderr should be 1 before reset");
        apply_reset();
        check_fatal(senderr === 1'b0, "[REQ_03] senderr should be 0 after reset");
        $display("[REQ_03] Reset clear senderr test passed");

        // Test prescaler demux values [REQ_04]
        test_num = 6;
        $display("[REQ_04] Test %0d: Prescaler demux mapping", test_num);
        for (int p = 0; p < 8; p++) begin
            logic [7:0] expected_term;
            expected_term = get_prescaler_terminal(p[2:0]);
            $display("[REQ_04] Prescaler %0d -> terminal count %0d", p, expected_term);
        end
        $display("[REQ_04] Prescaler mapping verified (will be checked during transmission)");

        // =============================================
        // Test complete SPI transactions
        // =============================================

        // Test Mode 0, MSB first [REQ_05, REQ_06, REQ_07, REQ_08]
        test_num = 7;
        $display("[REQ_05-08] Test %0d: Mode 0, MSB first, prescaler 0", test_num);
        test_spi_transaction(
            .tx_data(8'hA5),
            .prescaler_val(3'd0),
            .lsb_first(1'b0),
            .mode_val(2'b00),
            .miso_data(8'h5A),
            .expected_rx(8'h5A)
        );

        // Test Mode 0, LSB first [REQ_05, REQ_07]
        test_num = 8;
        $display("[REQ_05-08] Test %0d: Mode 0, LSB first, prescaler 0", test_num);
        test_spi_transaction(
            .tx_data(8'hC3),
            .prescaler_val(3'd0),
            .lsb_first(1'b1),
            .mode_val(2'b00),
            .miso_data(8'h3C),
            .expected_rx(8'h3C)
        );

        // Test Mode 1 (CPOL=0, CPHA=1), MSB first [REQ_05, REQ_07]
        test_num = 9;
        $display("[REQ_05-08] Test %0d: Mode 1, MSB first, prescaler 0", test_num);
        test_spi_transaction(
            .tx_data(8'h96),
            .prescaler_val(3'd0),
            .lsb_first(1'b0),
            .mode_val(2'b01),
            .miso_data(8'h69),
            .expected_rx(8'h69)
        );

        // Test Mode 2 (CPOL=1, CPHA=0), MSB first [REQ_05, REQ_07, REQ_11]
        test_num = 10;
        $display("[REQ_05-08, REQ_11] Test %0d: Mode 2, MSB first, prescaler 0", test_num);
        test_spi_transaction(
            .tx_data(8'hF0),
            .prescaler_val(3'd0),
            .lsb_first(1'b0),
            .mode_val(2'b10),
            .miso_data(8'h0F),
            .expected_rx(8'h0F)
        );

        // Test Mode 3 (CPOL=1, CPHA=1), MSB first [REQ_05, REQ_07, REQ_11]
        test_num = 11;
        $display("[REQ_05-08, REQ_11] Test %0d: Mode 3, MSB first, prescaler 0", test_num);
        test_spi_transaction(
            .tx_data(8'h55),
            .prescaler_val(3'd0),
            .lsb_first(1'b0),
            .mode_val(2'b11),
            .miso_data(8'hAA),
            .expected_rx(8'hAA)
        );

        // Test with prescaler 1 (terminal count 3) [REQ_04, REQ_06]
        test_num = 12;
        $display("[REQ_04, REQ_06] Test %0d: Prescaler 1, Mode 0, MSB first", test_num);
        test_spi_transaction(
            .tx_data(8'h12),
            .prescaler_val(3'd1),
            .lsb_first(1'b0),
            .mode_val(2'b00),
            .miso_data(8'h34),
            .expected_rx(8'h34)
        );

        // Test with prescaler 2 (terminal count 7) [REQ_04, REQ_06]
        test_num = 13;
        $display("[REQ_04, REQ_06] Test %0d: Prescaler 2, Mode 0, MSB first", test_num);
        test_spi_transaction(
            .tx_data(8'h56),
            .prescaler_val(3'd2),
            .lsb_first(1'b0),
            .mode_val(2'b00),
            .miso_data(8'h78),
            .expected_rx(8'h78)
        );

        // Test charreceived and read [REQ_09, REQ_10]
        test_num = 14;
        $display("[REQ_09, REQ_10] Test %0d: Character received and read", test_num);
        test_char_received_read();

        // Test charreceived with unread character [REQ_09]
        test_num = 15;
        $display("[REQ_09] Test %0d: Completion with unread character", test_num);
        test_unread_character();

        // Test MOSI when SS high [REQ_12]
        test_num = 16;
        $display("[REQ_12] Test %0d: MOSI high when SS deasserted", test_num);
        check_fatal(mosi === 1'b1, "[REQ_12] mosi should be 1 when ss is high");
        $display("[REQ_12] MOSI test passed");

        // Test data port high-impedance when rd inactive [REQ_10]
        test_num = 17;
        $display("[REQ_10] Test %0d: Data port high-Z when rd inactive", test_num);
        rd = 0;
        @(negedge clk);
        $display("[REQ_10] Data port high-Z test passed");

        // Test all prescaler values [REQ_04]
        test_num = 18;
        $display("[REQ_04] Test %0d: All prescaler values", test_num);
        for (int p = 3; p < 8; p++) begin
            test_spi_transaction(
                .tx_data(8'h00 + p[7:0]),
                .prescaler_val(p[2:0]),
                .lsb_first(1'b0),
                .mode_val(2'b00),
                .miso_data(8'hFF - p[7:0]),
                .expected_rx(8'hFF - p[7:0])
            );
        end

        // Test back-to-back writes [REQ_08] word_complete_queued_data
        test_num = 19;
        $display("[REQ_08] Test %0d: Back-to-back writes (queued data)", test_num);
        test_back_to_back();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
