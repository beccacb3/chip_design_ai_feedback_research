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
    always #5 clk = ~clk; // 100 MHz clock

    // Expected state tracking
    logic [WORD_LEN-1:0] expected_mosi_bits;
    logic [WORD_LEN-1:0] expected_miso_bits;
    logic [WORD_LEN-1:0] received_data;
    int bit_count;
    logic transaction_active;
    logic lsbfirst_int;
    logic [1:0] mode_int;
    logic cpol, cpha;
    logic prev_sck;
    logic sck_rising, sck_falling;
    logic sample_edge, shift_edge;
    logic [WORD_LEN-1:0] tx_data;
    logic [WORD_LEN-1:0] rx_data;
    logic charreceived_toggle;
    logic prev_charreceived;

    // Tasks
    task automatic reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'd0;
        miso = 0;
        res_senderr = 0;
        transaction_active = 0;
        charreceived_toggle = 0;
        prev_charreceived = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    task automatic write_data(input [WORD_LEN-1:0] wdata);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) @(posedge clk);
        @(negedge clk);
        data_oe = 1;
        data_drive = wdata;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_oe = 0;
        @(posedge clk);
    endtask

    task automatic read_data(output [WORD_LEN-1:0] rdata);
        // Wait until charreceived toggles
        logic prev_cr;
        prev_cr = charreceived;
        while (charreceived === prev_cr) @(posedge clk);
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        rdata = data;
        @(posedge clk);
    endtask

    task automatic configure_spi(input logic lsb, input logic [1:0] spi_mode, input logic [2:0] presc);
        @(negedge clk);
        lsbfirst = lsb;
        mode = spi_mode;
        prescaller = presc;
        @(posedge clk);
    endtask

    function automatic void update_mode_params();
        cpol = mode_int[1];
        cpha = mode_int[0];
        // Sampling edge: for CPHA=0, sample on first edge (rising if CPOL=0, falling if CPOL=1)
        //                for CPHA=1, sample on second edge (falling if CPOL=0, rising if CPOL=1)
        // Shift edge: opposite of sample edge
        if (cpha == 0) begin
            sample_edge = (cpol == 0) ? 1 : 0; // 1 = rising, 0 = falling
            shift_edge  = (cpol == 0) ? 0 : 1;
        end else begin
            sample_edge = (cpol == 0) ? 0 : 1;
            shift_edge  = (cpol == 0) ? 1 : 0;
        end
    endfunction

    task automatic wait_for_ss_low();
        while (ss !== 1'b0) @(posedge clk);
    endtask

    task automatic wait_for_ss_high();
        while (ss !== 1'b1) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        rst = 1;
        miso = 0;
        data_oe = 0;
        data_drive = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'd0;
        res_senderr = 0;
        transaction_active = 0;
        charreceived_toggle = 0;
        prev_charreceived = 0;

        // Release reset
        @(posedge clk);
        rst = 0;
        @(posedge clk);

        // Test scenarios
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();

        $display("PASS: [REQ_08]");
        $finish;
    end

    // Edge detection
    always @(posedge clk) begin
        prev_sck <= sck;
        sck_rising <= (sck == 1 && prev_sck == 0);
        sck_falling <= (sck == 0 && prev_sck == 1);
    end

    // Monitor transaction and check MOSI bit timing
    always @(posedge clk) begin
        if (rst) begin
            transaction_active <= 0;
            bit_count <= 0;
            tx_data <= 0;
            rx_data <= 0;
            lsbfirst_int <= 0;
            mode_int <= 0;
            charreceived_toggle <= 0;
        end else begin
            if (ss == 0 && transaction_active == 0) begin
                // Transaction started
                transaction_active <= 1;
                bit_count <= 0;
                lsbfirst_int <= lsbfirst;
                mode_int <= mode;
                update_mode_params();
                tx_data <= data_drive; // Capture the data that was written
                rx_data <= 0;
            end

            if (transaction_active) begin
                // Check MOSI on shift edge
                if ((shift_edge && sck_rising) || (!shift_edge && sck_falling)) begin
                    if (bit_count < WORD_LEN) begin
                        logic expected_bit;
                        if (lsbfirst_int)
                            expected_bit = tx_data[bit_count];
                        else
                            expected_bit = tx_data[WORD_LEN - 1 - bit_count];

                        if (mosi !== expected_bit) begin
                            $fatal(1, "FAIL: [REQ_08] MOSI bit mismatch at bit %0d. Expected %b, got %b", bit_count, expected_bit, mosi);
                        end
                        bit_count <= bit_count + 1;
                    end
                end

                // Sample MISO on sample edge
                if ((sample_edge && sck_rising) || (!sample_edge && sck_falling)) begin
                    if (bit_count > 0 && bit_count <= WORD_LEN) begin
                        if (lsbfirst_int)
                            rx_data[bit_count - 1] <= miso;
                        else
                            rx_data[WORD_LEN - bit_count] <= miso;
                    end
                end

                // Check transaction completion
                if (bit_count == WORD_LEN) begin
                    transaction_active <= 0;
                    // charreceived should toggle
                    if (charreceived === charreceived_toggle) begin
                        $fatal(1, "FAIL: [REQ_08] charreceived did not toggle after word completion");
                    end
                    charreceived_toggle <= charreceived;
                end
            end
        end
    end

    // Scenario: msb_mosi_phase
    task automatic test_msb_mosi_phase();
        $display("Running test_msb_mosi_phase...");
        reset_dut();
        configure_spi(0, 2'b00, 3'd0); // MSB first, mode 0 (CPOL=0, CPHA=0)
        // Mode 0: CPOL=0, CPHA=0 -> sample on rising, shift on falling
        // Write data
        write_data(8'hA5);
        // Wait for transaction to start
        wait_for_ss_low();
        // Transaction monitor will check MOSI bits on shift edges
        wait_for_ss_high();
        // Read received data
        read_data(received_data);
        $display("test_msb_mosi_phase completed.");
    endtask

    // Scenario: lsb_mosi_phase
    task automatic test_lsb_mosi_phase();
        $display("Running test_lsb_mosi_phase...");
        reset_dut();
        configure_spi(1, 2'b10, 3'd0); // LSB first, mode 2 (CPOL=1, CPHA=0)
        // Mode 2: CPOL=1, CPHA=0 -> sample on falling, shift on rising
        write_data(8'h5A);
        wait_for_ss_low();
        wait_for_ss_high();
        read_data(received_data);
        $display("test_lsb_mosi_phase completed.");
    endtask

    // Scenario: word_complete
    task automatic test_word_complete();
        $display("Running test_word_complete...");
        reset_dut();
        configure_spi(0, 2'b00, 3'd0); // MSB first, mode 0
        // Set MISO to known pattern
        miso = 1;
        write_data(8'hFF);
        wait_for_ss_low();
        // After 8 bits, transaction should complete
        wait_for_ss_high();
        // Check that charreceived toggled
        if (charreceived === prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_08] charreceived did not change after word completion");
        end
        prev_charreceived <= charreceived;
        // Read data and verify
        read_data(received_data);
        if (received_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_08] Received data mismatch. Expected 8'hFF, got 8'h%02X", received_data);
        end
        $display("test_word_complete completed.");
    endtask

    // Scenario: word_complete_no_more_data
    task automatic test_word_complete_no_more_data();
        $display("Running test_word_complete_no_more_data...");
        reset_dut();
        configure_spi(0, 2'b00, 3'd0); // MSB first, mode 0
        write_data(8'h33);
        wait_for_ss_low();
        wait_for_ss_high();
        // After transaction, ss should be high (deasserted)
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] SS not deasserted after word completion with no more data");
        end
        // Module should return to idle (buffempty should be 1 after read)
        read_data(received_data);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] Buffer not empty after reading received data");
        end
        $display("test_word_complete_no_more_data completed.");
    endtask

    // Scenario: word_complete_queued_data
    task automatic test_word_complete_queued_data();
        $display("Running test_word_complete_queued_data...");
        reset_dut();
        configure_spi(0, 2'b00, 3'd0); // MSB first, mode 0

        // Write first data
        write_data(8'hAA);
        // Write second data (queued)
        write_data(8'h55);

        // First transaction
        wait_for_ss_low();
        wait_for_ss_high();
        // After first word completes, if there's queued data, SS should stay low or go low again quickly
        // According to spec: "slave select is deasserted if no more data"
        // With queued data, SS should not be deasserted for long, or a new transaction starts
        // Check that a second transaction occurs
        // Wait a few cycles to see if SS goes low again
        repeat(5) @(posedge clk);
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_08] SS did not stay low/restart for queued data");
        end
        wait_for_ss_high();

        // Read both received data
        read_data(received_data);
        if (received_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_08] First received data mismatch. Expected 8'hAA, got 8'h%02X", received_data);
        end
        read_data(received_data);
        if (received_data !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_08] Second received data mismatch. Expected 8'h55, got 8'h%02X", received_data);
        end
        $display("test_word_complete_queued_data completed.");
    endtask

endmodule
