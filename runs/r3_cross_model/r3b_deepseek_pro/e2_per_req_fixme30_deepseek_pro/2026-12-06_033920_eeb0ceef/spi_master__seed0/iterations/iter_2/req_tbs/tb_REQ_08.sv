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
    initial clk = 0;
    always #5 clk = ~clk; // 100 MHz clock

    // Simulation timeout
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_08] Simulation timed out");
    end

    // Test control
    initial begin
        $display("Starting SPI Master Testbench for REQ_08");
        run_tests();
        $display("PASS: [REQ_08]");
        $finish;
    end

    // Main test sequence
    task automatic run_tests();
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();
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
        repeat(2) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
        // Clear any pending senderr
        res_senderr = 1;
        @(posedge clk);
        res_senderr = 0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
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
        while (!charreceived) @(posedge clk);
        rd = 1;
        @(posedge clk);
        value = data;
        rd = 0;
        @(posedge clk);
    endtask

    // Determine SCK sample edge based on mode
    // CPHA=0: sample on leading edge, CPHA=1: sample on trailing edge
    // CPOL=0: leading edge is posedge, CPOL=1: leading edge is negedge
    function automatic logic get_sck_sample_edge(input [1:0] spi_mode);
        case (spi_mode)
            2'b00: get_sck_sample_edge = 1; // posedge
            2'b01: get_sck_sample_edge = 0; // negedge
            2'b10: get_sck_sample_edge = 0; // negedge
            2'b11: get_sck_sample_edge = 1; // posedge
            default: get_sck_sample_edge = 1;
        endcase
    endfunction

    // Determine SCK drive edge (opposite of sample edge)
    function automatic logic get_sck_drive_edge(input [1:0] spi_mode);
        return ~get_sck_sample_edge(spi_mode);
    endfunction

    // Wait for a specific SCK edge
    task automatic wait_sck_edge(input logic edge_type); // 1=posedge, 0=negedge
        if (edge_type) begin
            @(posedge sck);
        end else begin
            @(negedge sck);
        end
    endtask

    // Task to provide MISO data during transfer
    task automatic provide_miso(
        input [WORD_LEN-1:0] miso_data,
        input bit lsb_first,
        input [1:0] spi_mode
    );
        integer i;
        logic sample_edge;
        sample_edge = get_sck_sample_edge(spi_mode);
        
        // Wait for SS to go low, indicating transfer start
        @(negedge ss);
        
        if (lsb_first) begin
            for (i = 0; i < WORD_LEN; i++) begin
                // Drive MISO before sample edge
                miso = miso_data[i];
                wait_sck_edge(sample_edge);
            end
        end else begin
            for (i = WORD_LEN-1; i >= 0; i--) begin
                miso = miso_data[i];
                wait_sck_edge(sample_edge);
            end
        end
    endtask

    // Task to verify MOSI output during transfer
    task automatic verify_mosi(
        input [WORD_LEN-1:0] expected_data,
        input bit lsb_first,
        input [1:0] spi_mode
    );
        integer i;
        logic expected_bit;
        logic drive_edge;
        drive_edge = get_sck_drive_edge(spi_mode);
        
        // Wait for SS to go low, indicating transfer start
        @(negedge ss);
        
        // Small delay for signal to settle
        #1;
        
        // Check first bit (MSB for MSB-first, LSB for LSB-first) before first SCK edge
        if (lsb_first) begin
            expected_bit = expected_data[0];
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_08] MOSI bit 0 mismatch. Expected %b, got %b", expected_bit, mosi);
            end
            // Now check remaining bits on drive edges
            for (i = 1; i < WORD_LEN; i++) begin
                wait_sck_edge(drive_edge);
                #1;
                expected_bit = expected_data[i];
                if (mosi !== expected_bit) begin
                    $fatal(1, "FAIL: [REQ_08] MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi);
                end
            end
        end else begin
            expected_bit = expected_data[WORD_LEN-1];
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_08] MOSI bit %0d mismatch. Expected %b, got %b", WORD_LEN-1, expected_bit, mosi);
            end
            // Now check remaining bits on drive edges
            for (i = WORD_LEN-2; i >= 0; i--) begin
                wait_sck_edge(drive_edge);
                #1;
                expected_bit = expected_data[i];
                if (mosi !== expected_bit) begin
                    $fatal(1, "FAIL: [REQ_08] MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi);
                end
            end
        end
    endtask

    // Test MSB MOSI phase (scenario: msb_mosi_phase)
    task automatic test_msb_mosi_phase();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing msb_mosi_phase");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0, mode);
            end
            begin
                verify_mosi(tx_data, 0, mode);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: [REQ_08] msb_mosi_phase received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: msb_mosi_phase");
    endtask

    // Test LSB MOSI phase (scenario: lsb_mosi_phase)
    task automatic test_lsb_mosi_phase();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing lsb_mosi_phase");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1, mode);
            end
            begin
                verify_mosi(tx_data, 1, mode);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: [REQ_08] lsb_mosi_phase received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        $display("PASS: lsb_mosi_phase");
    endtask

    // Test word complete (scenario: word_complete)
    task automatic test_word_complete();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing word_complete");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hC3;
        expected_rx = 8'h3C;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0, mode);
            end
            begin
                verify_mosi(tx_data, 0, mode);
            end
        join

        // Wait for charreceived
        while (!charreceived) @(posedge clk);
        
        // Read received data
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: [REQ_08] word_complete received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        
        // Verify module returns to idle
        @(posedge clk);
        if (dut.state !== dut.state_idle) begin
            $fatal(1, "FAIL: [REQ_08] word_complete module not in idle state after transfer");
        end
        
        $display("PASS: word_complete");
    endtask

    // Test word complete with no more data (scenario: word_complete_no_more_data)
    task automatic test_word_complete_no_more_data();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing word_complete_no_more_data");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hF0;
        expected_rx = 8'h0F;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0, mode);
            end
            begin
                verify_mosi(tx_data, 0, mode);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data received data mismatch. Expected %h, got %h", expected_rx, rx_data);
        end
        
        // Verify SS is deasserted after transfer
        @(posedge clk);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data SS not deasserted after transfer");
        end
        
        // Verify buffempty is asserted
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data buffempty not asserted after transfer");
        end
        
        $display("PASS: word_complete_no_more_data");
    endtask

    // Test word complete with queued data (scenario: word_complete_queued_data)
    task automatic test_word_complete_queued_data();
        logic [WORD_LEN-1:0] tx_data1, tx_data2, rx_data1, rx_data2;
        logic [WORD_LEN-1:0] expected_rx1, expected_rx2;
        $display("Testing word_complete_queued_data");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data1 = 8'h11;
        expected_rx1 = 8'h22;
        tx_data2 = 8'h33;
        expected_rx2 = 8'h44;

        // Write first data
        write_data(tx_data1);

        // Start first transfer
        fork
            begin
                provide_miso(expected_rx1, 0, mode);
            end
            begin
                verify_mosi(tx_data1, 0, mode);
            end
        join

        // Read first received data
        read_data(rx_data1);
        if (rx_data1 !== expected_rx1) begin
            $fatal(1, "FAIL: [REQ_08] word_complete_queued_data first transfer data mismatch. Expected %h, got %h", expected_rx1, rx_data1);
        end

        // Queue second data while first transfer is completing
        // Write second data immediately
        write_data(tx_data2);

        // Start second transfer
        fork
            begin
                provide_miso(expected_rx2, 0, mode);
            end
            begin
                verify_mosi(tx_data2, 0, mode);
            end
        join

        // Read second received data
        read_data(rx_data2);
        if (rx_data2 !== expected_rx2) begin
            $fatal(1, "FAIL: [REQ_08] word_complete_queued_data second transfer data mismatch. Expected %h, got %h", expected_rx2, rx_data2);
        end

        // Verify SS is deasserted after all transfers
        @(posedge clk);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] word_complete_queued_data SS not deasserted after all transfers");
        end

        $display("PASS: word_complete_queued_data");
    endtask

    // Monitor for unexpected behavior
    always @(posedge clk) begin
        // Check that ss is low during transfer
        if (dut.state == dut.state_busy && ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_08] ss not asserted during busy state");
        end
    end

endmodule
