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
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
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

    // Clock generation
    always #5 clk = ~clk;

    // Test control
    integer test_num = 0;
    integer bit_idx;
    logic [WORD_LEN-1:0] expected_rx_data;
    logic [WORD_LEN-1:0] tx_data;
    logic [WORD_LEN-1:0] rx_data;
    logic prev_charreceived;
    logic prev_buffempty;
    logic prev_senderr;

    // SPI mode helpers
    function automatic logic sck_idle_polarity(input [1:0] m);
        return m[1];
    endfunction

    function automatic logic sample_edge_is_rising(input [1:0] m);
        if (m[0] == 1'b0) begin
            return (m[1] == 1'b0);
        end else begin
            return (m[1] == 1'b1);
        end
    endfunction

    function automatic logic shift_edge_is_rising(input [1:0] m);
        if (m[0] == 1'b0) begin
            return (m[1] == 1'b1);
        end else begin
            return (m[1] == 1'b0);
        end
    endfunction

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to reset DUT
    task automatic do_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        res_senderr <= 1'b0;
        miso <= 1'b1;
        wait_clks(5);
        rst <= 1'b0;
        wait_clks(2);
    endtask

    // Task to write data to DUT.
    // Drives wr and data at negedge, holds through one posedge for DUT sampling,
    // then deasserts at the following negedge.
    // Caller should NOT wait for an additional posedge after this task;
    // the task returns after the deassertion negedge, and buffempty is valid
    // after a small delay or at the next negedge.
    task automatic write_data(input [WORD_LEN-1:0] d);
        @(negedge clk);
        data_oe <= 1'b1;
        data_drive <= d;
        wr <= 1'b1;
        @(posedge clk);  // DUT samples wr=1 here
        @(negedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
    endtask

    // Task to write data and then wait for posedge (for normal use)
    task automatic write_data_and_sync(input [WORD_LEN-1:0] d);
        write_data(d);
        @(posedge clk);
    endtask

    // Task to read data from DUT.
    // Asserts rd at negedge, holds through one posedge, deasserts at next negedge.
    // Returns the data value sampled at the deassertion negedge.
    task automatic read_data(output [WORD_LEN-1:0] d);
        @(negedge clk);
        rd <= 1'b1;
        @(posedge clk);
        @(negedge clk);
        rd <= 1'b0;
        d = data;
        @(posedge clk);
    endtask

    // Task to provide slave response on MISO
    task automatic slave_respond(input [WORD_LEN-1:0] slave_data,
                                 input [1:0] spi_mode,
                                 input lsb_first);
        logic [WORD_LEN-1:0] shift_reg;
        integer i;
        shift_reg = slave_data;

        @(negedge ss);

        for (i = 0; i < WORD_LEN; i++) begin
            if (shift_edge_is_rising(spi_mode)) begin
                @(posedge sck);
            end else begin
                @(negedge sck);
            end
            if (lsb_first) begin
                miso <= shift_reg[0];
                shift_reg = shift_reg >> 1;
            end else begin
                miso <= shift_reg[WORD_LEN-1];
                shift_reg = shift_reg << 1;
            end
        end

        @(posedge ss);
        miso <= 1'b1;
    endtask

    // Task to monitor a complete SPI transaction and check results
    task automatic check_spi_transaction(
        input [WORD_LEN-1:0] tx_data_val,
        input [WORD_LEN-1:0] expected_rx,
        input [1:0] spi_mode,
        input lsb_first,
        input [2:0] presc
    );
        logic [WORD_LEN-1:0] captured_mosi;
        logic [WORD_LEN-1:0] captured_miso;
        integer i;
        logic sample_rise;

        @(negedge ss);

        if (sck !== sck_idle_polarity(spi_mode)) begin
            $fatal(1, "FAIL: Test %0d - SCK idle polarity incorrect. Expected %b, got %b",
                   test_num, sck_idle_polarity(spi_mode), sck);
        end

        captured_mosi = '0;
        captured_miso = '0;
        sample_rise = sample_edge_is_rising(spi_mode);

        for (i = 0; i < WORD_LEN; i++) begin
            if (sample_rise) begin
                @(posedge sck);
            end else begin
                @(negedge sck);
            end

            if (lsb_first) begin
                captured_mosi[i] = mosi;
                captured_miso[i] = miso;
            end else begin
                captured_mosi[WORD_LEN-1-i] = mosi;
                captured_miso[WORD_LEN-1-i] = miso;
            end
        end

        @(posedge ss);

        if (captured_mosi !== tx_data_val) begin
            $fatal(1, "FAIL: Test %0d - MOSI data mismatch. Expected 0x%h, got 0x%h",
                   test_num, tx_data_val, captured_mosi);
        end

        if (captured_miso !== expected_rx) begin
            $fatal(1, "FAIL: Test %0d - MISO data mismatch. Expected 0x%h, got 0x%h",
                   test_num, expected_rx, captured_miso);
        end
    endtask

    // Task to run a complete write-read test
    task automatic run_spi_test(
        input [WORD_LEN-1:0] tx_val,
        input [WORD_LEN-1:0] slave_val,
        input [1:0] spi_mode,
        input lsb_first_val,
        input [2:0] presc_val
    );
        automatic logic [WORD_LEN-1:0] rd_val;
        test_num++;

        @(negedge clk);
        mode <= spi_mode;
        lsbfirst <= lsb_first_val;
        prescaller <= presc_val;
        @(posedge clk);

        write_data_and_sync(tx_val);

        fork
            begin
                slave_respond(slave_val, spi_mode, lsb_first_val);
            end
            begin
                check_spi_transaction(tx_val, slave_val, spi_mode, lsb_first_val, presc_val);
            end
        join

        wait_clks(5);

        read_data(rd_val);

        if (rd_val !== slave_val) begin
            $fatal(1, "FAIL: Test %0d - Read data mismatch. Expected 0x%h, got 0x%h",
                   test_num, slave_val, rd_val);
        end

        $display("Test %0d PASSED: mode=%b, lsbfirst=%b, presc=%0d, tx=0x%h, rx=0x%h",
                 test_num, spi_mode, lsb_first_val, presc_val, tx_val, slave_val);
    endtask

    // =============================================
    // Main test sequence
    // =============================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        miso = 1'b1;

        // Apply reset
        do_reset();

        // =============================================
        // Test 1: Check reset state
        // =============================================
        test_num++;
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - buffempty should be 1 after reset, got %b", test_num, buffempty);
        end
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - ss should be 1 after reset, got %b", test_num, ss);
        end
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - senderr should be 0 after reset, got %b", test_num, senderr);
        end
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - charreceived should be 0 after reset, got %b", test_num, charreceived);
        end
        $display("Test %0d PASSED: Reset state check", test_num);

        // =============================================
        // Test 2: Write to full buffer (senderr check)
        // Use slowest prescaler (7) so transaction does not complete
        // before we can check buffempty and attempt a second write.
        // =============================================
        test_num++;
        // Set slow prescaler before writing
        @(negedge clk);
        prescaller <= 3'd7;
        mode <= 2'b00;
        lsbfirst <= 1'b0;
        @(posedge clk);

        // Write first data using write_data (returns after deassertion negedge)
        write_data(8'hA5);

        // After write_data returns, buffempty should be updated.
        // Add a small delay to allow combinational propagation, then check.
        #1;
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - buffempty should be 0 after write, got %b", test_num, buffempty);
        end

        // Try to write again while buffer is full
        @(negedge clk);
        data_oe <= 1'b1;
        data_drive <= 8'h5A;
        wr <= 1'b1;
        @(posedge clk);  // DUT samples wr=1 with full buffer
        @(negedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);

        // Check senderr
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - senderr should be 1 after writing to full buffer, got %b", test_num, senderr);
        end
        $display("Test %0d PASSED: Write to full buffer error", test_num);

        // =============================================
        // Test 3: Reset senderr and complete pending transaction
        // =============================================
        test_num++;
        // Reset senderr
        @(negedge clk);
        res_senderr <= 1'b1;
        @(posedge clk);
        @(negedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - senderr should be 0 after res_senderr, got %b", test_num, senderr);
        end

        // Complete the pending transaction from the first write (8'hA5)
        // The second write (8'h5A) was rejected, so only one transaction is pending.
        fork
            begin
                slave_respond(8'hFF, 2'b00, 1'b0);
            end
            begin
                check_spi_transaction(8'hA5, 8'hFF, 2'b00, 1'b0, 3'd7);
            end
        join
        wait_clks(5);

        // Read the received data
        read_data(rx_data);
        if (rx_data !== 8'hFF) begin
            $fatal(1, "FAIL: Test %0d - Read data mismatch after error recovery. Expected 0xFF, got 0x%h", test_num, rx_data);
        end
        $display("Test %0d PASSED: Error recovery and read", test_num);

        // =============================================
        // Test 4: Read from empty buffer
        // =============================================
        test_num++;
        // Ensure buffer is empty
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - buffempty should be 1 before read from empty, got %b", test_num, buffempty);
        end
        // Attempt read from empty buffer
        @(negedge clk);
        rd <= 1'b1;
        @(posedge clk);
        @(negedge clk);
        rd <= 1'b0;
        @(posedge clk);
        // Specification does not mandate specific behavior for read from empty,
        // but we verify no fatal error occurs and buffempty remains 1.
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - buffempty should remain 1 after read from empty, got %b", test_num, buffempty);
        end
        $display("Test %0d PASSED: Read from empty buffer", test_num);

        // =============================================
        // Tests 5-8: All SPI modes with MSB first
        // =============================================
        run_spi_test(8'h55, 8'hAA, 2'b00, 1'b0, 3'd0);
        run_spi_test(8'h33, 8'hCC, 2'b01, 1'b0, 3'd0);
        run_spi_test(8'h0F, 8'hF0, 2'b10, 1'b0, 3'd0);
        run_spi_test(8'h78, 8'h87, 2'b11, 1'b0, 3'd0);

        // ==============================================
        // Tests 9-12: All SPI modes with LSB first
        // ==============================================
        run_spi_test(8'h55, 8'hAA, 2'b00, 1'b1, 3'd0);
        run_spi_test(8'h33, 8'hCC, 2'b01, 1'b1, 3'd0);
        run_spi_test(8'h0F, 8'hF0, 2'b10, 1'b1, 3'd0);
        run_spi_test(8'h78, 8'h87, 2'b11, 1'b1, 3'd0);

        // =============================================
        // Tests 13-16: Different prescaler values
        // =============================================
        run_spi_test(8'hA5, 8'h5A, 2'b00, 1'b0, 3'd1);
        run_spi_test(8'hA5, 8'h5A, 2'b00, 1'b0, 3'd2);
        run_spi_test(8'hA5, 8'h5A, 2'b00, 1'b0, 3'd4);
        run_spi_test(8'hA5, 8'h5A, 2'b00, 1'b0, 3'd7);

        // =============================================
        // Test 17: Back-to-back transactions
        // =============================================
        test_num++;
        @(negedge clk);
        mode <= 2'b00;
        lsbfirst <= 1'b0;
        prescaller <= 3'd0;
        @(posedge clk);

        // First transaction
        write_data_and_sync(8'h11);
        fork
            begin
                slave_respond(8'h22, 2'b00, 1'b0);
            end
            begin
                check_spi_transaction(8'h11, 8'h22, 2'b00, 1'b0, 3'd0);
            end
        join
        wait_clks(5);
        read_data(rx_data);
        if (rx_data !== 8'h22) begin
            $fatal(1, "FAIL: Test %0d - First back-to-back read mismatch. Expected 0x22, got 0x%h", test_num, rx_data);
        end

        // Second transaction immediately
        write_data_and_sync(8'h33);
        fork
            begin
                slave_respond(8'h44, 2'b00, 1'b0);
            end
            begin
                check_spi_transaction(8'h33, 8'h44, 2'b00, 1'b0, 3'd0);
            end
        join
        wait_clks(5);
        read_data(rx_data);
        if (rx_data !== 8'h44) begin
            $fatal(1, "FAIL: Test %0d - Second back-to-back read mismatch. Expected 0x44, got 0x%h", test_num, rx_data);
        end
        $display("Test %0d PASSED: Back-to-back transactions", test_num);

        // =============================================
        // Test 18: charreceived toggling
        // =============================================
        test_num++;
        write_data_and_sync(8'h99);
        fork
            begin
                slave_respond(8'h66, 2'b00, 1'b0);
            end
            begin
                check_spi_transaction(8'h99, 8'h66, 2'b00, 1'b0, 3'd0);
            end
        join
        wait_clks(5);
        read_data(rx_data);
        if (rx_data !== 8'h66) begin
            $fatal(1, "FAIL: Test %0d - charreceived test read mismatch. Expected 0x66, got 0x%h", test_num, rx_data);
        end

        // Check that charreceived toggles on next transaction
        prev_charreceived = charreceived;
        write_data_and_sync(8'h77);
        fork
            begin
                slave_respond(8'h88, 2'b00, 1'b0);
            end
            begin
                check_spi_transaction(8'h77, 8'h88, 2'b00, 1'b0, 3'd0);
            end
        join
        wait_clks(5);
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: Test %0d - charreceived should toggle on new reception", test_num);
        end
        read_data(rx_data);
        if (rx_data !== 8'h88) begin
            $fatal(1, "FAIL: Test %0d - charreceived toggle read mismatch. Expected 0x88, got 0x%h", test_num, rx_data);
        end
        $display("Test %0d PASSED: charreceived toggling", test_num);

        // =============================================
        // Test 19: SS behavior during transaction
        // =============================================
        test_num++;
        write_data_and_sync(8'h42);
        fork
            begin
                slave_respond(8'h24, 2'b00, 1'b0);
            end
            begin
                @(negedge ss);
                if (ss !== 1'b0) begin
                    $fatal(1, "FAIL: Test %0d - SS should be low during transaction", test_num);
                end
                @(posedge ss);
                if (ss !== 1'b1) begin
                    $fatal(1, "FAIL: Test %0d - SS should be high after transaction", test_num);
                end
            end
        join
        wait_clks(5);
        read_data(rx_data);
        if (rx_data !== 8'h24) begin
            $fatal(1, "FAIL: Test %0d - SS test read mismatch. Expected 0x24, got 0x%h", test_num, rx_data);
        end
        $display("Test %0d PASSED: SS behavior", test_num);

        // =============================================
        // Test 20: All-zero data
        // =============================================
        run_spi_test(8'h00, 8'h00, 2'b00, 1'b0, 3'd0);

        // ==============================================
        // Test 21: All-ones data
        // ==============================================
        run_spi_test(8'hFF, 8'hFF, 2'b00, 1'b0, 3'd0);

        // ==============================================
        // Test 22: Mode 0 with LSB first and prescaler
        // ==============================================
        run_spi_test(8'h12, 8'h34, 2'b00, 1'b1, 3'd3);

        // =============================================
        // Test 23: Mode 3 with MSB first and prescaler
        // =============================================
        run_spi_test(8'hAB, 8'hCD, 2'b11, 1'b0, 3'd5);

        // =============================================
        // Test 24: senderr persistence and res_senderr
        // =============================================
        test_num++;
        // Set slow prescaler
        @(negedg clk);
        prescaller <= 3'd7;
        mode <= 2'b00;
        lsbfirst <= 1'b0;
        @(posedg clk);

        // Write first data
        write_data(8'hC3);
        #1;
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - buffempty should be 0 after first write", test_num);
        end

        // Attempt second write to full buffer
        @(negedge clk);
        data_oe <= 1'b1;
        data_drive <= 8'h3C;
        wr <= 1'b1;
        @(posedge clk);
        @(negedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedg clk);

        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - senderr should be 1 after second write", test_num);
        end

        // Check senderr persists
        wait_clks(10);
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - senderr should persist until res_senderr", test_num);
        end

        // Reset senderr
        @(negedge clk);
        res_senderr <= 1'b1;
        @(posedge clk);
        @(negedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - senderr should be 0 after res_senderr", test_num);
        end

        // Complete pending transaction
        fork
            begin
                slave_respond(8'hE7, 2'b00, 1'b0);
            end
            begin
                check_spi_transaction(8'hC3, 8'hE7, 2'b00, 1'b0, 3'd7);
            end
        join
        wait_clks(5);
        read_data(rx_data);
        if (rx_data !== 8'hE7) begin
            $fatal(1, "FAIL: Test %0d - Read data mismatch. Expected 0xE7, got 0x%h", test_num, rx_data);
        end
        $display("Test %0d PASSED: senderr persistence and res_senderr", test_num);

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Timeout - simulation did not complete within time limit");
    end

endmodule
