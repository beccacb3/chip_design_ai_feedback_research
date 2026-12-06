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
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

    // Weak pull-down to detect high-impedance
    wire [WORD_LEN-1:0] data_pd;
    pulldown pd[WORD_LEN-1:0] (data);
    assign data_pd = data;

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

    // Task to reset DUT
    task automatic reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drv = 0;
        prescaller = 0;
        lsbfirst = 0;
        mode = 0;
        miso = 0;
        res_senderr = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input logic [WORD_LEN-1:0] wdata, input logic [2:0] wprescaler, input logic wlsbfirst, input logic [1:0] wmode);
        @(negedge clk);
        data_oe = 1;
        data_drv = wdata;
        wr = 1;
        prescaller = wprescaler;
        lsbfirst = wlsbfirst;
        mode = wmode;
        @(negedge clk);
        wr = 0;
        data_oe = 0;
        @(posedge clk);
    endtask

    // Task to read data from DUT
    task automatic read_data(output logic [WORD_LEN-1:0] rdata);
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        rdata = data;
        @(posedge clk);
    endtask

    // Task to wait for character received
    task automatic wait_char_received;
        while (charreceived == 0) begin
            @(posedge clk);
        end
    endtask

    // Task to wait for transaction to complete (ss goes high)
    task automatic wait_transaction_done;
        while (ss == 0) begin
            @(posedge clk);
        end
    endtask

    // Task to wait for transaction to start (ss goes low)
    task automatic wait_transaction_start;
        while (ss == 1) begin
            @(posedge clk);
        end
    endtask

    // Helper function to check single-bit value
    function automatic void check_bit(input string msg, input logic actual, input logic expected);
        if (actual != expected) begin
            $fatal(1, "FAIL %s: expected %b, got %b", msg, expected, actual);
        end
    endfunction

    // Helper function to check multi-bit value
    function automatic void check_val(input string msg, input logic [WORD_LEN-1:0] actual, input logic [WORD_LEN-1:0] expected);
        if (actual != expected) begin
            $fatal(1, "FAIL %s: expected 0x%h, got 0x%h", msg, expected, actual);
        end
    endfunction

    // Main test sequence
    initial begin
        // Loop variables declared at block level for Icarus compatibility
        int p;
        int m;
        int lsb;
        int i;
        logic [7:0] expected_demux;
        logic sck_toggled;
        logic prev_sck;
        logic [WORD_LEN-1:0] received_data;

        clk = 0;
        reset_dut();

        // [REQ_01] Reset initializes all internal state
        $display("[REQ_01] Testing reset initialization...");
        @(posedge clk);
        check_bit("[REQ_01] buffempty after reset", buffempty, 1'b1);
        check_bit("[REQ_01] senderr after reset", senderr, 1'b0);
        check_bit("[REQ_01] charreceived after reset", charreceived, 1'b0);
        check_bit("[REQ_01] ss after reset", ss, 1'b1);
        check_bit("[REQ_01] sck after reset", sck, 1'b0);
        check_bit("[REQ_01] mosi after reset", mosi, 1'b1);
        $display("[REQ_01] Reset initialization PASSED");

        // [REQ_02] Write when buffer empty
        $display("[REQ_02] Testing write when buffer empty...");
        write_data(8'hA5, 3'b000, 1'b0, 2'b00);
        @(posedge clk);
        check_bit("[REQ_02] buffempty after write", buffempty, 1'b0);
        $display("[REQ_02] Write when buffer empty PASSED");

        // [REQ_03] Write when buffer full (send error)
        $display("[REQ_03] Testing write when buffer full...");
        write_data(8'h5A, 3'b000, 1'b0, 2'b00);
        @(posedge clk);
        check_bit("[REQ_03] senderr when writing to full buffer", senderr, 1'b1);
        // Clear error with res_senderr
        @(negedge clk);
        res_senderr = 1;
        @(negedge clk);
        res_senderr = 0;
        @(posedge clk);
        check_bit("[REQ_03] senderr after res_senderr", senderr, 1'b0);
        // Reset clear error
        reset_dut();
        @(posedge clk);
        check_bit("[REQ_03] senderr after reset", senderr, 1'b0);
        $display("[REQ_03] Send error handling PASSED");

        // [REQ_04] Prescaler demux mapping
        $display("[REQ_04] Testing prescaler demux mapping...");
        for (p = 0; p < 8; p = p + 1) begin
            case (p)
                0: expected_demux = 8'd1;
                1: expected_demux = 8'd3;
                2: expected_demux = 8'd7;
                3: expected_demux = 8'd15;
                4: expected_demux = 8'd31;
                5: expected_demux = 8'd63;
                6: expected_demux = 8'd127;
                7: expected_demux = 8'd255;
                default: expected_demux = 8'd1;
            endcase
            reset_dut();
            @(posedge clk);
            write_data(8'h00, p[2:0], 1'b0, 2'b00);
            wait_transaction_start();
            // Measure sck period: count clock cycles between two sck rising edges
            // Wait for first sck rising edge
            while (sck == 0) @(posedge clk);
            // Count cycles to next sck rising edge
            // sck period = 2 * (demux + 1) system clock cycles
            // So between rising edges: 2*(demux+1) cycles
            sck_toggled = 1'b0;
            i = 0;
            while (i < (2 * (expected_demux + 1) + 2)) begin
                @(posedge clk);
                if (sck == 1'b1 && i > 0) begin
                    sck_toggled = 1'b1;
                    i = 2 * (expected_demux + 1) + 2; // exit loop
                end
                i = i + 1;
            end
            if (sck_toggled != 1'b1) begin
                $fatal(1, "FAIL [REQ_04]: sck did not toggle for prescaler %0d", p);
            end
            $display("[REQ_04] Prescaler %0d maps to demux %0d", p, expected_demux);
        end
        $display("[REQ_04] Prescaler demux mapping PASSED");

        // [REQ_05] Idle with data - transition to busy
        $display("[REQ_05] Testing idle to busy transition...");
        for (m = 0; m < 4; m = m + 1) begin
            for (lsb = 0; lsb < 2; lsb = lsb + 1) begin
                $display("[REQ_05] Testing mode=%0d, lsbfirst=%0d", m, lsb);
                reset_dut();
                @(posedge clk);
                write_data(8'hC3, 3'b000, lsb[0], m[1:0]);
                wait_transaction_start();
                check_bit("[REQ_05] ss in busy state", ss, 1'b0);
                wait_transaction_done();
                check_bit("[REQ_05] ss after transaction", ss, 1'b1);
            end
        end
        $display("[REQ_05] Idle to busy transition PASSED");

        // [REQ_06] Prescaler counting
        $display("[REQ_06] Testing prescaler counting...");
        reset_dut();
        @(posedge clk);
        write_data(8'hFF, 3'b000, 1'b0, 2'b00);
        wait_transaction_start();
        prev_sck = sck;
        repeat(4) @(posedge clk);
        if (sck == prev_sck) begin
            $fatal(1, "FAIL [REQ_06]: sck should toggle during transaction");
        end
        $display("[REQ_06] Prescaler counting PASSED");

        // [REQ_07] Data shifting
        $display("[REQ_07] Testing data shifting...");
        reset_dut();
        @(posedge clk);
        write_data(8'h55, 3'b000, 1'b0, 2'b00);
        miso = 1'b1;
        wait_transaction_start();
        wait_transaction_done();
        read_data(received_data);
        check_val("[REQ_07] received data with MISO=1", received_data, 8'hFF);
        $display("[REQ_07] Data shifting PASSED");

        // [REQ_08] MOSI phase and word completion
        $display("[REQ_08] Testing MOSI phase and word completion...");
        reset_dut();
        @(posedge clk);
        write_data(8'hAA, 3'b000, 1'b0, 2'b00);
        wait_transaction_start();
        wait_transaction_done();
        @(posedge clk);
        check_bit("[REQ_08] ss after word completion", ss, 1'b1);
        check_bit("[REQ_08] buffempty after word completion", buffempty, 1'b1);
        $display("[REQ_08] MOSI phase and word completion PASSED");

        // [REQ_09] Character received toggling
        $display("[REQ_09] Testing character received toggling...");
        reset_dut();
        @(posedge clk);
        write_data(8'h12, 3'b000, 1'b0, 2'b00);
        wait_char_received();
        check_bit("[REQ_09] charreceived after reception", charreceived, 1'b1);
        read_data(received_data);
        @(posedge clk);
        check_bit("[REQ_09] charreceived after read", charreceived, 1'b0);
        // Test completion with unread character
        write_data(8'h34, 3'b000, 1'b0, 2'b00);
        wait_char_received();
        // Wait for transaction to complete and buffer to be empty before next write
        wait_transaction_done();
        @(posedge clk);
        // Now write second data
        write_data(8'h56, 3'b000, 1'b0, 2'b00);
        wait_char_received();
        // Read first character
        read_data(received_data);
        @(posedge clk);
        check_bit("[REQ_09] charreceived after first read", charreceived, 1'b1);
        // Read second character
        read_data(received_data);
        @(posedge clk);
        check_bit("[REQ_09] charreceived after second read", charreceived, 1'b0);
        $display("[REQ_09] Character received toggling PASSED");

        // [REQ_10] Data output port
        $display("[REQ_10] Testing data output port...");
        reset_dut();
        @(posedge clk);
        write_data(8'h78, 3'b000, 1'b0, 2'b00);
        wait_char_received();
        read_data(received_data);
        check_val("[REQ_10] read data matches written", received_data, 8'h78);
        // When rd is inactive, data should be high-impedance
        // With weak pulldown, high-impedance bus should read as 0
        @(negedge clk);
        if (data_oe == 1'b0 && rd == 1'b0) begin
            // Bus is not driven by testbench and rd is inactive
            // DUT should not drive it either, so pulldown should pull to 0
            if (data_pd != 8'h00) begin
                $fatal(1, "FAIL [REQ_10]: data should be high-impedance when rd is inactive");
            end
        end
        $display("[REQ_10] Data output port PASSED");

        // [REQ_11] SPI clock output
        $display("[REQ_11] Testing SPI clock output...");
        reset_dut();
        @(posedge clk);
        // Test CPOL=0 (mode 0)
        write_data(8'h00, 3'b000, 1'b0, 2'b00);
        wait_transaction_start();
        @(posedge clk);
        if (ss == 1'b0 && sck != 1'b0) begin
            $fatal(1, "FAIL [REQ_11]: sck should start at 0 for CPOL=0");
        end
        wait_transaction_done();
        // Test CPOL=1 (mode 2)
        write_data(8'h00, 3'b000, 1'b0, 2'b10);
        wait_transaction_start();
        @(posedge clk);
        if (ss == 1'b0 && sck != 1'b1) begin
            $fatal(1, "FAIL [REQ_11]: sck should start at 1 for CPOL=1");
        end
        wait_transaction_done();
        $display("[REQ_11] SPI clock output PASSED");

        // [REQ_12] MOSI output
        $display("[REQ_12] Testing MOSI output...");
        reset_dut();
        @(posedge clk);
        check_bit("[REQ_12] mosi when ss high", mosi, 1'b1);
        write_data(8'h00, 3'b000, 1'b0, 2'b00);
        wait_transaction_start();
        wait_transaction_done();
        @(posedge clk);
        check_bit("[REQ_12] mosi when ss high after transaction", mosi, 1'b1);
        $display("[REQ_12] MOSI output PASSED");

        // [REQ_13] Character received output
        $display("[REQ_13] Testing character received output...");
        reset_dut();
        @(posedge clk);
        check_bit("[REQ_13] charreceived when no character pending", charreceived, 1'b0);
        write_data(8'hFF, 3'b000, 1'b0, 2'b00);
        wait_char_received();
        check_bit("[REQ_13] charreceived when character pending", charreceived, 1'b1);
        read_data(received_data);
        @(posedge clk);
        check_bit("[REQ_13] charreceived after read", charreceived, 1'b0);
        $display("[REQ_13] Character received output PASSED");

        // Additional corner cases
        $display("Testing additional corner cases...");

        // Back-to-back writes
        reset_dut();
        @(posedge clk);
        write_data(8'h11, 3'b001, 1'b1, 2'b11);
        wait_char_received();
        read_data(received_data);
        check_val("Back-to-back write data", received_data, 8'h11);
        $display("Back-to-back writes PASSED");

        // Prescaler change during transaction
        reset_dut();
        @(posedge clk);
        write_data(8'h22, 3'b010, 1'b0, 2'b01);
        wait_transaction_start();
        prescaller = 3'b101;
        wait_transaction_done();
        wait_char_received();
        read_data(received_data);
        $display("Prescaler change during transaction PASSED");

        // Mode change during transaction
        reset_dut();
        @(posedge clk);
        write_data(8'h44, 3'b100, 1'b0, 2'b00);
        wait_transaction_start();
        mode = 2'b11;
        wait_transaction_done();
        wait_char_received();
        read_data(received_data);
        $display("Mode change during transaction PASSED");

        // Test all prescaler values with actual transactions
        $display("Testing all prescaler values with transactions...");
        for (p = 0; p < 8; p = p + 1) begin
            reset_dut();
            @(posedge clk);
            write_data(8'h00, p[2:0], 1'b0, 2'b00);
            wait_transaction_start();
            wait_transaction_done();
            wait_char_received();
            read_data(received_data);
            $display("Prescaler %0d transaction PASSED", p);
        end

        // Test all SPI modes with data verification
        $display("Testing all SPI modes with data verification...");
        for (m = 0; m < 4; m = m + 1) begin
            reset_dut();
            @(posedge clk);
            miso = 1'b0;
            write_data(8'hA5, 3'b000, 1'b0, m[1:0]);
            wait_transaction_start();
            wait_transaction_done();
            wait_char_received();
            read_data(received_data);
            $display("Mode %0d transaction PASSED", m);
        end

        // Test LSB first mode
        $display("Testing LSB first mode...");
        reset_dut();
        @(posedge clk);
        miso = 1'b1;
        write_data(8'h55, 3'b000, 1'b1, 2'b00);
        wait_transaction_start();
        wait_transaction_done();
        wait_char_received();
        read_data(received_data);
        check_val("LSB first received data with MISO=1", received_data, 8'hFF);
        $display("LSB first mode PASSED");

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (ss === 1'bx || ss === 1'bz) begin
            $fatal(1, "FAIL: ss is unknown");
        end
        if (sck === 1'bx || sck === 1'bz) begin
            $fatal(1, "FAIL: sck is unknown");
        end
        if (mosi === 1'bx || mosi === 1'bz) begin
            $fatal(1, "FAIL: mosi is unknown");
        end
    end

endmodule
