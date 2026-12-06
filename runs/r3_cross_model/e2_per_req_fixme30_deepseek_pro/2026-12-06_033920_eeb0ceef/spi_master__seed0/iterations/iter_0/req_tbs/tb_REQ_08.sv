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

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drv;
    logic data_drv_en;
    assign data = data_drv_en ? data_drv : {WORD_LEN{1'bz}};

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

    // Test control
    initial begin
        $display("Starting SPI Master Testbench for REQ_08");
        run_tests();
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Main test sequence
    task automatic run_tests();
        // Test configurations
        test_mode_0_msb();
        test_mode_0_lsb();
        test_mode_1_msb();
        test_mode_1_lsb();
        test_mode_2_msb();
        test_mode_2_lsb();
        test_mode_3_msb();
        test_mode_3_lsb();
        test_prescaler_variations();
        test_consecutive_transfers();
        test_error_conditions();
    endtask

    // Helper task to reset DUT
    task automatic reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_drv_en = 0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'd0;
        res_senderr = 0;
        miso = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
        // Clear any pending senderr
        res_senderr = 1;
        @(posedge clk);
        res_senderr = 0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) @(posedge clk);
        data_drv_en = 1;
        data_drv = value;
        wr = 1;
        @(posedge clk);
        wr = 0;
        data_drv_en = 0;
        @(posedge clk);
    endtask

    // Task to read data from DUT
    task automatic read_data(output [WORD_LEN-1:0] value);
        // Wait for charreceived
        while (!charreceived) @(posedge clk);
        rd = 1;
        @(posedge clk);
        value = data;
        rd = 0;
        @(posedge clk);
    endtask

    // Task to provide MISO data during transfer
    task automatic provide_miso(input [WORD_LEN-1:0] miso_data, input bit lsb_first);
        integer i;
        if (lsb_first) begin
            for (i = 0; i < WORD_LEN; i++) begin
                // Wait for SCK edge where MISO is sampled
                // Sampling occurs on opposite phase of MOSI drive
                // We need to align with DUT's sampling point
                @(posedge clk); // Wait for internal state update
                // Provide bit
                miso = miso_data[i];
                // Wait for next SCK edge
                @(negedge sck or posedge sck);
            end
        end else begin
            for (i = WORD_LEN-1; i >= 0; i--) begin
                @(posedge clk);
                miso = miso_data[i];
                @(negedge sck or posedge sck);
            end
        end
    endtask

    // Task to verify MOSI output during transfer
    task automatic verify_mosi(input [WORD_LEN-1:0] expected_data, input bit lsb_first);
        integer i;
        logic expected_bit;
        if (lsb_first) begin
            for (i = 0; i < WORD_LEN; i++) begin
                expected_bit = expected_data[i];
                // Wait for MOSI to be driven (on appropriate SCK edge)
                @(posedge clk);
                // Check MOSI after it should be stable
                if (mosi !== expected_bit) begin
                    $fatal(1, "FAIL: MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi);
                end
                // Wait for next SCK edge
                @(negedge sck or posedge sck);
            end
        end else begin
            for (i = WORD_LEN-1; i >= 0; i--) begin
                expected_bit = expected_data[i];
                @(posedge clk);
                if (mosi !== expected_bit) begin
                    $fatal(1, "FAIL: MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi);
                end
                @(negedge sck or posedge sck);
            end
        end
    endtask

    // Test SPI Mode 0 (CPOL=0, CPHA=0) with MSB first
    task automatic test_mode_0_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 0, MSB first");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0; // Fastest clock

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        // Start write
        write_data(tx_data);

        // Provide MISO data and verify MOSI simultaneously
        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        // Read received data
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 0 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 0, MSB first");
    endtask

    // Test SPI Mode 0 (CPOL=0, CPHA=0) with LSB first
    task automatic test_mode_0_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 0, LSB first");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 0 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 0, LSB first");
    endtask

    // Test SPI Mode 1 (CPOL=0, CPHA=1) with MSB first
    task automatic test_mode_1_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 1, MSB first");
        reset_dut();
        mode = 2'b01;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hC3;
        expected_rx = 8'h3C;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 1 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 1, MSB first");
    endtask

    // Test SPI Mode 1 (CPOL=0, CPHA=1) with LSB first
    task automatic test_mode_1_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 1, LSB first");
        reset_dut();
        mode = 2'b01;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hC3;
        expected_rx = 8'h3C;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 1 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 1, LSB first");
    endtask

    // Test SPI Mode 2 (CPOL=1, CPHA=0) with MSB first
    task automatic test_mode_2_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 2, MSB first");
        reset_dut();
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hF0;
        expected_rx = 8'h0F;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 2 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 2, MSB first");
    endtask

    // Test SPI Mode 2 (CPOL=1, CPHA=0) with LSB first
    task automatic test_mode_2_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 2, LSB first");
        reset_dut();
        mode = 2'b10;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hF0;
        expected_rx = 8'h0F;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 2 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 2, LSB first");
    endtask

    // Test SPI Mode 3 (CPOL=1, CPHA=1) with MSB first
    task automatic test_mode_3_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 3, MSB first");
        reset_dut();
        mode = 2'b11;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hAA;
        expected_rx = 8'h55;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 3 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 3, MSB first");
    endtask

    // Test SPI Mode 3 (CPOL=1, CPHA=1) with LSB first
    task automatic test_mode_3_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 3, LSB first");
        reset_dut();
        mode = 2'b11;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hAA;
        expected_rx = 8'h55;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Mode 3 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: Mode 3, LSB first");
    endtask

    // Test with different prescaler values
    task automatic test_prescaler_variations();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing prescaler variations");
        
        // Test with prescaler = 1 (slower clock)
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd1;
        
        tx_data = 8'h12;
        expected_rx = 8'h34;
        
        write_data(tx_data);
        
        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join        
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Prescaler 1 data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        
        // Test with prescaler = 7 (slowest clock)
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd7;
        
        tx_data = 8'h56;
        expected_rx = 8'h78;        
        write_data(tx_data);        
        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join        
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: Prescaler 7 data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        
        $display("PASS: Prescaler variations");
    endtask

    // Test consecutive transfers
    task automatic test_consecutive_transfers();
        logic [WORD_LEN-1:0] tx_data1, tx_data2, rx_data1, rx_data2;
        logic [WORD_LEN-1:0] expected_rx1, expected_rx2;
        $display("Testing consecutive transfers");
        
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;
        
        tx_data1 = 8'h11;
        expected_rx1 = 8'h22;
        tx_data2 = 8'h33;
        expected_rx2 = 8'h44;
        
        // First transfer
        write_data(tx_data1);
        fork
            begin
                provide_miso(expected_rx1, 0);
            end
            begin
                verify_mosi(tx_data1, 0);
            end
        join
        read_data(rx_data1);
        if (rx_data1 !== expected_rx1) begin
            $fatal(1, "FAIL: First consecutive transfer data mismatch. Expected %h, got %h", expected_rx1, rx_data1);
        end
        
        // Second transfer immediately after
        write_data(tx_data2);
        fork
            begin
                provide_miso(expected_rx2, 0);
            end
            begin
                verify_mosi(tx_data2, 0);
            end
        join
        read_data(rx_data2);
        if (rx_data2 !== expected_rx2) begin
            $fatal(1, "FAIL: Second consecutive transfer data mismatch. Expected %h, got %h", expected_rx2, rx_data2);
        end
        
        $display("PASS: Consecutive transfers");
    endtask

    // Test error conditions
    task automatic test_error_conditions();
        logic [WORD_LEN-1:0] tx_data, rx_data;
        $display("Testing error conditions");
        
        // Test write to full buffer
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd7; // Slow clock to keep buffer busy
        
        tx_data = 8'hAA;
        write_data(tx_data); // This should start transfer
        
        // Try to write again while busy
        @(posedge clk);
        data_drv_en = 1;
        data_drv = 8'hBB;
        wr = 1;
        @(posedge clk);
        wr = 0;
        data_drv_en = 0;
        @(posedge clk);
        
        // Check senderr is asserted
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: senderr not asserted on write to full buffer");
        end
        
        // Reset senderr
        res_senderr = 1;
        @(posedge clk);
        res_senderr = 0;
        @(posedge clk);
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: senderr not cleared after res_senderr");
        end
        
        // Complete the transfer
        provide_miso(8'h00, 0);
        read_data(rx_data);
        
        // Test read from empty buffer
        @(posedge clk);
        rd = 1;
        @(posedge clk);
        rd = 0;
        @(posedge clk);
        // Should not cause error but buffempty should be high
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: buffempty not asserted when buffer is empty");
        end
        
        $display("PASS: Error conditions");
    endtask

    // Monitor for unexpected behavior
    always @(posedge clk) begin
        // Check that ss is low during transfer
        if (dut.state == dut.state_busy && ss !== 1'b0) begin
            $fatal(1, "FAIL: ss not asserted during busy state");
        end
    end

endmodule
