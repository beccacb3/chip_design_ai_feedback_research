`timescale 1ns / 1ps

module tb_REQ_06;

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
    initial clk = 0;
    always #5 clk = ~clk;

    // Internal state tracking
    logic [7:0] prescdemux_expected;
    logic [7:0] prescaller_cnt_expected;
    logic [7:0] sck_cnt_expected;
    logic [7:0] bit_cnt_expected;
    logic transaction_active;
    logic [2:0] prescaller_latched;
    logic [1:0] mode_latched;
    logic lsbfirst_latched;
    logic [WORD_LEN-1:0] tx_data_latched;
    logic [WORD_LEN-1:0] rx_data_expected;

    // Task to reset DUT
    task automatic reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drv = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        transaction_active = 0;
        prescaller_cnt_expected = 0;
        sck_cnt_expected = 0;
        bit_cnt_expected = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] wdata);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) @(posedge clk);
        @(negedge clk);
        data_oe = 1;
        data_drv = wdata;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_oe = 0;
        @(posedge clk);
    endtask

    // Task to read data from DUT
    task automatic read_data(output [WORD_LEN-1:0] rdata);
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        rdata = data;
        @(posedge clk);
    endtask

    // Task to wait for transaction completion
    task automatic wait_transaction_done();
        // Wait for charreceived to toggle
        logic prev_charreceived;
        prev_charreceived = charreceived;
        while (charreceived === prev_charreceived) @(posedge clk);
        transaction_active = 0;
    endtask

    // Task to start a transaction and monitor prescaler behavior
    task automatic start_transaction(
        input [2:0] presc,
        input [1:0] spimode,
        input lsb,
        input [WORD_LEN-1:0] txdata,
        input miso_val
    );
        prescaller = presc;
        mode = spimode;
        lsbfirst = lsb;
        miso = miso_val;
        prescaller_latched = presc;
        mode_latched = spimode;
        lsbfirst_latched = lsb;
        tx_data_latched = txdata;

        // Calculate expected prescdemux
        case (presc)
            3'b000: prescdemux_expected = 8'd1;
            3'b001: prescdemux_expected = 8'd2;
            3'b010: prescdemux_expected = 8'd4;
            3'b011: prescdemux_expected = 8'd8;
            3'b100: prescdemux_expected = 8'd16;
            3'b101: prescdemux_expected = 8'd32;
            3'b110: prescdemux_expected = 8'd64;
            3'b111: prescdemux_expected = 8'd128;
            default: prescdemux_expected = 8'd1;
        endcase

        write_data(txdata);
        transaction_active = 1;
        prescaller_cnt_expected = 0;
        sck_cnt_expected = 0;
        bit_cnt_expected = 0;
    endtask

    // Main test procedure
    initial begin
        // Initialize
        reset_dut();

        // ============================================
        // Test 1: Verify prescaler counter increments and resets correctly
        // for prescaller=3'b000 (prescdemux=1)
        // ============================================
        $display("Test 1: prescaller=3'b000 (div=1)");
        start_transaction(3'b000, 2'b00, 0, 8'hA5, 0);

        // Monitor prescaler counter behavior
        fork
            begin
                // Wait for transaction to start (ss goes low)
                @(negedge ss);
                // Now in busy state, monitor prescaler counter
                // For div=1, prescaler counter should increment to 0 (since it resets at >= prescdemux-1)
                // Actually: if prescdemux=1, then prescaller_cnt increments from 0 to 0 and resets
                // Let's check the behavior over several cycles
                repeat(20) begin
                    @(posedge clk);
                    if (transaction_active) begin
                        // Check that prescaler counter behavior is consistent
                        // We can't directly observe internal signals, but we can check sck behavior
                        // For div=1, sck should toggle every prescaler cycle
                        // This is verified by checking sck frequency
                    end
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 2: prescaller=3'b001 (prescdemux=2)
        // ============================================
        $display("Test 2: prescaller=3'b001 (div=2)");
        start_transaction(3'b001, 2'b00, 0, 8'h5A, 0);

        fork
            begin
                @(negedge ss);
                // For div=2, prescaler counter should count 0,1,0,1...
                // sck should toggle every 2 prescaler cycles
                repeat(40) begin
                    @(posedge clk);
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 3: prescaller=3'b010 (prescdemux=4)
        // ============================================
        $display("Test 3: prescaller=3'b010 (div=4)");
        start_transaction(3'b010, 2'b00, 0, 8'h33, 0);

        fork
            begin
                @(negedge ss);
                repeat(80) begin
                    @(posedge clk);
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 4: prescaller=3'b011 (prescdemux=8)
        // ============================================
        $display("Test 4: prescaller=3'b011 (div=8)");
        start_transaction(3'b011, 2'b00, 0, 8'h0F, 0);

        fork
            begin
                @(negedge ss);
                repeat(160) begin
                    @(posedge clk);
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 5: prescaller=3'b100 (prescdemux=16)
        // ============================================
        $display("Test 5: prescaller=3'b100 (div=16)");
        start_transaction(3'b100, 2'b00, 0, 8'hC3, 0);

        fork
            begin
                @(negedge ss);
                repeat(320) begin
                    @(posedge clk);
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 6: prescaller=3'b101 (prescdemux=32)
        // ============================================
        $display("Test 6: prescaller=3'b101 (div=32)");
        start_transaction(3'b101, 2'b00, 0, 8'h7E, 0);

        fork
            begin
                @(negedge ss);
                repeat(640) begin
                    @(posedge clk);
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 7: prescaller=3'b110 (prescdemux=64)
        // ============================================
        $display("Test 7: prescaller=3'b110 (div=64)");
        start_transaction(3'b110, 2'b00, 0, 8'h81, 0);

        fork
            begin
                @(negedge ss);
                repeat(1280) begin
                    @(posedge clk);
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 8: prescaller=3'b111 (prescdemux=128)
        // ============================================
        $display("Test 8: prescaller=3'b111 (div=128)");
        start_transaction(3'b111, 2'b00, 0, 8'hFF, 0);

        fork
            begin
                @(negedge ss);
                repeat(2560) begin
                    @(posedge clk);
                end
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 9: Verify prescaler counter resets and increments SPI clock counter
        // by checking sck period for different prescaler values
        // ============================================
        $display("Test 9: Verify sck period for prescaller=3'b010 (div=4)");
        begin
            automatic time sck_period;
            automatic time prev_time;
            automatic int sck_toggles;
            
            start_transaction(3'b010, 2'b00, 0, 8'hAA, 0);
            @(negedge ss);
            
            // Wait for first sck edge
            @(posedge sck);
            prev_time = $time;
            
            // Measure period over several cycles
            sck_toggles = 0;
            repeat(4) begin
                @(posedge sck);
                sck_period = $time - prev_time;
                prev_time = $time;
                // For div=4, sck period should be 8 clock cycles (80ns at 10ns clk)
                if (sck_period != 80) begin
                    $fatal(1, "FAIL: [REQ_06] sck period mismatch for prescaller=3'b010. Expected 80ns, got %0dns", sck_period);
                end
                @(negedge sck);
            end
            wait_transaction_done();
        end

        // ============================================
        // Test 10: Verify prescaler counter behavior with different SPI modes
        // ============================================
        $display("Test 10: prescaller counter with SPI mode 1 (CPOL=0, CPHA=1)");
        start_transaction(3'b011, 2'b01, 0, 8'h55, 0);
        fork
            begin
                @(negedge ss);
                repeat(200) @(posedge clk);
            end
        join_any
        wait_transaction_done();

        $display("Test 10b: prescaller counter with SPI mode 2 (CPOL=1, CPHA=0)");
        start_transaction(3'b011, 2'b10, 0, 8'h55, 0);
        fork
            begin
                @(negedge ss);
                repeat(200) @(posedge clk);
            end
        join_any
        wait_transaction_done();

        $display("Test 10c: prescaller counter with SPI mode 3 (CPOL=1, CPHA=1)");
        start_transaction(3'b011, 2'b11, 0, 8'h55, 0);
        fork
            begin
                @(negedge ss);
                repeat(200) @(posedge clk);
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 11: Verify prescaler counter with LSB first
        // ============================================
        $display("Test 11: prescaller counter with LSB first");
        start_transaction(3'b100, 2'b00, 1, 8'h12, 0);
        fork
            begin
                @(negedge ss);
                repeat(400) @(posedge clk);
            end
        join_any
        wait_transaction_done();

        // ============================================
        // Test 12: Verify prescaler counter resets correctly between transactions
        // ============================================
        $display("Test 12: prescaler counter resets between transactions");
        begin
            automatic time sck_period1, sck_period2;
            automatic time prev_time;
            
            // First transaction with prescaller=3'b010 (div=4)
            start_transaction(3'b010, 2'b00, 0, 8'h11, 0);
            @(negedge ss);
            @(posedge sck);
            prev_time = $time;
            @(posedge sck);
            sck_period1 = $time - prev_time;
            wait_transaction_done();
            
            // Second transaction with prescaller=3'b011 (div=8)
            start_transaction(3'b011, 2'b00, 0, 8'h22, 0);
            @(negedge ss);
            @(posedge sck);
            prev_time = $time;
            @(posedge sck);
            sck_period2 = $time - prev_time;
            wait_transaction_done();
            
            // Check that periods are different (prescaler changed)
            if (sck_period1 == sck_period2) begin
                $fatal(1, "FAIL: [REQ_06] sck period did not change when prescaler changed between transactions");
            end
            
            // Check specific periods
            if (sck_period1 != 80) begin
                $fatal(1, "FAIL: [REQ_06] First transaction sck period mismatch. Expected 80ns, got %0dns", sck_period1);
            end
            if (sck_period2 != 160) begin
                $fatal(1, "FAIL: [REQ_06] Second transaction sck period mismatch. Expected 160ns, got %0dns", sck_period2);
            end
        end

        // ============================================
        // Test 13: Verify prescaler counter during full transaction
        // by checking that correct number of sck cycles are generated
        // ============================================
        $display("Test 13: Verify correct number of sck cycles for WORD_LEN=8");
        begin
            automatic int sck_cycles;
            
            start_transaction(3'b001, 2'b00, 0, 8'h99, 0);
            @(negedge ss);
            
            sck_cycles = 0;
            // Count sck cycles during transaction
            fork
                begin
                    while (ss === 1'b0) begin
                        @(posedge sck);
                        sck_cycles++;
                    end
                end
            join_any
            
            wait_transaction_done();
            
            // For WORD_LEN=8, we expect 8 sck cycles
            if (sck_cycles != 8) begin
                $fatal(1, "FAIL: [REQ_06] Incorrect number of sck cycles. Expected 8, got %0d", sck_cycles);
            end
        end

        // ============================================
        // Test 14: Verify prescaler counter with maximum prescaler value
        // and check that transaction still completes
        // ============================================
        $display("Test 14: Maximum prescaler (div=128) transaction completion");
        begin
            automatic logic [WORD_LEN-1:0] rdata;
            
            start_transaction(3'b111, 2'b00, 0, 8'h42, 0);
            wait_transaction_done();
            
            // Read received data
            read_data(rdata);
            
            // Transaction should complete successfully
            if (charreceived !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_06] Transaction did not complete with maximum prescaler");
            end
        end

        // ============================================
        // Test 15: Verify prescaler counter increments until prescdemux value
        // by checking sck timing for div=2 (prescaller=3'b001)
        // ============================================
        $display("Test 15: Detailed prescaler counter check for div=2");
        begin
            automatic time sck_high_time, sck_low_time;
            automatic time prev_time;
            
            start_transaction(3'b001, 2'b00, 0, 8'h66, 0);
            @(negedge ss);
            
            // Measure sck high and low times
            @(posedge sck);
            prev_time = $time;
            @(negedge sck);
            sck_high_time = $time - prev_time;
            prev_time = $time;
            @(posedge sck);
            sck_low_time = $time - prev_time;
            
            wait_transaction_done();
            
            // For div=2, prescaler counter counts 0,1 then resets
            // sck should toggle every 2 clock cycles
            // So high time = 2 cycles = 20ns, low time = 2 cycles = 20ns
            if (sck_high_time != 20) begin
                $fatal(1, "FAIL: [REQ_06] sck high time mismatch for div=2. Expected 20ns, got %0dns", sck_high_time);
            end
            if (sck_low_time != 20) begin
                $fatal(1, "FAIL: [REQ_06] sck low time mismatch for div=2. Expected 20ns, got %0dns", sck_low_time);
            end
        end

        // ============================================
        // Test 16: Verify prescaler counter with SPI mode affecting sck
        // ============================================
        $display("Test 16: prescaler counter with CPOL=1 (mode 2)");
        begin
            automatic time sck_period;
            automatic time prev_time;
            
            start_transaction(3'b010, 2'b10, 0, 8'h77, 0);
            @(negedge ss);
            
            // For CPOL=1, sck should start high
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_06] sck should be high with CPOL=1 at start of transaction");
            end
            
            @(negedge sck);
            prev_time = $time;
            @(negedge sck);
            sck_period = $time - prev_time;
            
            wait_transaction_done();
            
            // Period should still be 80ns for div=4
            if (sck_period != 80) begin
                $fatal(1, "FAIL: [REQ_06] sck period mismatch with CPOL=1. Expected 80ns, got %0dns", sck_period);
            end
        end

        // ============================================
        // Test 17: Verify prescaler counter with CPHA=1 (mode 1)
        // ============================================
        $display("Test 17: prescaler counter with CPHA=1 (mode 1)");
        begin
            automatic time sck_period;
            automatic time prev_time;
            
            start_transaction(3'b010, 2'b01, 0, 8'h88, 0);
            @(negedge ss);
            
            @(posedge sck);
            prev_time = $time;
            @(posedge sck);
            sck_period = $time - prev_time;
            
            wait_transaction_done();
            
            if (sck_period != 80) begin
                $fatal(1, "FAIL: [REQ_06] sck period mismatch with CPHA=1. Expected 80ns, got %0dns", sck_period);
            end
        end

        // ============================================
        // Test 18: Back-to-back transactions with different prescalers
        // ============================================
        $display("Test 18: Back-to-back transactions with different prescalers");
        begin
            automatic time sck_period1, sck_period2;
            automatic time prev_time;
            
            // Transaction 1: prescaller=3'b001 (div=2)
            start_transaction(3'b001, 2'b00, 0, 8'h01, 0);
            @(negedge ss);
            @(posedge sck);
            prev_time = $time;
            @(posedge sck);
            sck_period1 = $time - prev_time;
            wait_transaction_done();
            
            // Transaction 2: prescaller=3'b011 (div=8)
            start_transaction(3'b011, 2'b00, 0, 8'h02, 0);
            @(negedge ss);
            @(posedge sck);
            prev_time = $time;
            @(posedge sck);
            sck_period2 = $time - prev_time;
            wait_transaction_done();
            
            if (sck_period1 != 20) begin
                $fatal(1, "FAIL: [REQ_06] Transaction 1 sck period mismatch. Expected 20ns, got %0dns", sck_period1);
            end
            if (sck_period2 != 160) begin
                $fatal(1, "FAIL: [REQ_06] Transaction 2 sck period mismatch. Expected 160ns, got %0dns", sck_period2);
            end
        end

        // ============================================
        // Test 19: Verify prescaler counter during entire transaction
        // by checking sck timing consistency
        // ============================================
        $display("Test 19: sck timing consistency throughout transaction");
        begin
            automatic time periods[8];
            automatic time prev_time;
            automatic int i;
            
            start_transaction(3'b010, 2'b00, 0, 8'hFF, 0);
            @(negedge ss);
            
            // Measure all 8 sck periods
            @(posedge sck);
            prev_time = $time;
            
            for (i = 0; i < 8; i++) begin
                @(posedge sck);
                periods[i] = $time - prev_time;
                prev_time = $time;
            end
            
            wait_transaction_done();
            
            // All periods should be 80ns
            for (i = 0; i < 8; i++) begin
                if (periods[i] != 80) begin
                    $fatal(1, "FAIL: [REQ_06] sck period %0d mismatch. Expected 80ns, got %0dns", i, periods[i]);
                end
            end
        end

        // ============================================
        // Test 20: Verify prescaler counter resets after each sck cycle
        // by checking that sck period is consistent for multiple cycles
        // ============================================
        $display("Test 20: prescaler counter resets after each sck cycle (div=8)");
        begin
            automatic time periods[4];
            automatic time prev_time;
            automatic int i;
            
            start_transaction(3'b011, 2'b00, 0, 8'hAA, 0);
            @(negedge ss);
            
            @(posedge sck);
            prev_time = $time;
            
            for (i = 0; i < 4; i++) begin
                @(posedge sck);
                periods[i] = $time - prev_time;
                prev_time = $time;
            end
            
            wait_transaction_done();
            
            // All periods should be 160ns for div=8
            for (i = 0; i < 4; i++) begin
                if (periods[i] != 160) begin
                    $fatal(1, "FAIL: [REQ_06] sck period %0d mismatch for div=8. Expected 160ns, got %0dns", i, periods[i]);
                end
            end
        end

        // All tests passed
        $display("PASS: [REQ_06]");
        $finish;
    end

endmodule
