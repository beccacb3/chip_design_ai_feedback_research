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

    // Transaction tracking - using separate variables instead of struct
    logic [WORD_LEN-1:0] pending_tx_data;
    logic [WORD_LEN-1:0] pending_rx_data;
    logic                pending_lsbfirst;
    logic [1:0]          pending_mode;

    logic [WORD_LEN-1:0] active_tx_data;
    logic [WORD_LEN-1:0] active_rx_data;
    logic                active_lsbfirst;
    logic [1:0]          active_mode;

    logic tx_queued;
    logic transaction_active;
    int bit_count;
    logic prev_sck;
    logic sck_rising;
    logic sck_falling;
    logic cpol;
    logic cpha;
    logic sample_edge; // 1 = rising, 0 = falling
    logic shift_edge;  // 1 = rising, 0 = falling
    logic [WORD_LEN-1:0] rx_shift;
    logic charreceived_prev;
    logic charreceived_toggle_expected;

    // Edge detection for sck - combinational to avoid race
    assign sck_rising  = (sck == 1'b1 && prev_sck == 1'b0);
    assign sck_falling = (sck == 1'b0 && prev_sck == 1'b1);

    always @(posedge clk) begin
        prev_sck <= sck;
    end

    // Update mode parameters based on active transaction
    function automatic void update_mode_params(logic [1:0] m);
        cpol = m[1];
        cpha = m[0];
        if (cpha == 0) begin
            sample_edge = (cpol == 0) ? 1 : 0;
            shift_edge  = (cpol == 0) ? 0 : 1;
        end else begin
            sample_edge = (cpol == 0) ? 0 : 1;
            shift_edge  = (cpol == 0) ? 1 : 0;
        end
    endfunction

    // Tasks
    task automatic reset_dut;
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
        tx_queued = 0;
        bit_count = 0;
        charreceived_prev = 0;
        charreceived_toggle_expected = 0;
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

        // Queue the transaction with the data we just wrote
        pending_tx_data = wdata;
        pending_rx_data = 0;
        pending_lsbfirst = lsbfirst;
        pending_mode = mode;
        tx_queued = 1;
    endtask

    task automatic read_data(output [WORD_LEN-1:0] rdata);
        logic prev_cr;
        prev_cr = charreceived;
        // Wait for charreceived to toggle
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

    task automatic wait_for_ss_low;
        while (ss !== 1'b0) @(posedge clk);
    endtask

    task automatic wait_for_ss_high;
        while (ss !== 1'b1) @(posedge clk);
    endtask

    // Main transaction monitor
    always @(posedge clk) begin
        if (rst) begin
            transaction_active <= 0;
            bit_count <= 0;
            active_tx_data <= 0;
            active_rx_data <= 0;
            active_lsbfirst <= 0;
            active_mode <= 0;
            rx_shift <= 0;
            charreceived_prev <= 0;
            charreceived_toggle_expected <= 0;
        end else begin
            // Track charreceived for toggle detection
            charreceived_prev <= charreceived;

            // Start of transaction: ss goes low
            if (ss == 1'b0 && transaction_active == 0 && tx_queued == 1) begin
                transaction_active <= 1;
                bit_count <= 0;
                active_tx_data <= pending_tx_data;
                active_rx_data <= 0;
                active_lsbfirst <= pending_lsbfirst;
                active_mode <= pending_mode;
                tx_queued <= 0;
                rx_shift <= 0;
                update_mode_params(pending_mode);
            end

            // During transaction
            if (transaction_active) begin
                // Check MOSI on shift edge
                if ((shift_edge && sck_rising) || (!shift_edge && sck_falling)) begin
                    if (bit_count < WORD_LEN) begin
                        logic expected_bit;
                        if (active_lsbfirst)
                            expected_bit = active_tx_data[bit_count];
                        else
                            expected_bit = active_tx_data[WORD_LEN - 1 - bit_count];

                        if (mosi !== expected_bit) begin
                            $fatal(1, "FAIL: [REQ_08] MOSI bit mismatch at bit %0d. Expected %b, got %b",
                                   bit_count, expected_bit, mosi);
                        end
                        bit_count <= bit_count + 1;
                    end
                end

                // Sample MISO on sample edge
                if ((sample_edge && sck_rising) || (!sample_edge && sck_falling)) begin
                    if (bit_count > 0 && bit_count <= WORD_LEN) begin
                        if (active_lsbfirst)
                            rx_shift[bit_count - 1] <= miso;
                        else
                            rx_shift[WORD_LEN - bit_count] <= miso;
                    end
                end

                // Transaction complete
                if (bit_count == WORD_LEN) begin
                    transaction_active <= 0;
                    // charreceived should toggle (be different from previous value)
                    if (charreceived === charreceived_prev) begin
                        $fatal(1, "FAIL: [REQ_08] charreceived did not toggle after word completion");
                    end
                end
            end
        end
    end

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
        tx_queued = 0;
        bit_count = 0;
        charreceived_prev = 0;
        charreceived_toggle_expected = 0;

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

    // Scenario: MSB first, mode 0 - verify MOSI bits on shift edges
    task automatic test_msb_mosi_phase;
        logic [WORD_LEN-1:0] rdata;
        $display("Running test_msb_mosi_phase...");
        reset_dut();
        configure_spi(0, 2'b00, 3'd0); // MSB first, mode 0 (CPOL=0, CPHA=0)
        // Mode 0: sample on rising, shift on falling
        write_data(8'hA5);
        wait_for_ss_low();
        wait_for_ss_high();
        read_data(rdata);
        $display("test_msb_mosi_phase completed.");
    endtask

    // Scenario: LSB first, mode 2 - verify MOSI bits on shift edges
    task automatic test_lsb_mosi_phase;
        logic [WORD_LEN-1:0] rdata;
        $display("Running test_lsb_mosi_phase...");
        reset_dut();
        configure_spi(1, 2'b10, 3'd0); // LSB first, mode 2 (CPOL=1, CPHA=0)
        // Mode 2: sample on falling, shift on rising
        write_data(8'h5A);
        wait_for_ss_low();
        wait_for_ss_high();
        read_data(rdata);
        $display("test_lsb_mosi_phase completed.");
    endtask

    // Scenario: word complete - verify charreceived and received data
    task automatic test_word_complete;
        logic [WORD_LEN-1:0] rdata;
        $display("Running test_word_complete...");
        reset_dut();
        configure_spi(0, 2'b00, 3'd0); // MSB first, mode 0
        miso = 1; // Drive MISO high so received data should be all 1s
        write_data(8'hFF);
        wait_for_ss_low();
        wait_for_ss_high();
        read_data(rdata);
        if (rdata !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_08] Received data mismatch. Expected 8'hFF, got 8'h%02X", rdata);
        end
        $display("test_word_complete completed.");
    endtask

    // Scenario: word complete with no more data - SS deasserted, returns to idle
    task automatic test_word_complete_no_more_data;
        logic [WORD_LEN-1:0] rdata;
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
        read_data(rdata);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] Buffer not empty after reading received data");
        end
        $display("test_word_complete_no_more_data completed.");
    endtask

    // Scenario: word complete with queued data - continuous transaction
    task automatic test_word_complete_queued_data;
        logic [WORD_LEN-1:0] rdata;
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

        // After first word completes, with queued data, a new transaction should start
        // Wait a few cycles to see if SS goes low again
        repeat(5) @(posedge clk);
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_08] SS did not stay low/restart for queued data");
        end
        wait_for_ss_high();

        // Read both received data
        read_data(rdata);
        if (rdata !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_08] First received data mismatch. Expected 8'hAA, got 8'h%02X", rdata);
        end
        read_data(rdata);
        if (rdata !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_08] Second received data mismatch. Expected 8'h55, got 8'h%02X", rdata);
        end
        $display("test_word_complete_queued_data completed.");
    endtask

endmodule
