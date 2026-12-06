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

    // Simulation timeout to prevent infinite hangs
    initial begin
        #10000000;
        $fatal(1, "FAIL: [REQ_06] Simulation timed out after 10ms");
    end

    // Task to reset DUT
    task reset_dut;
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
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task write_data;
        input [WORD_LEN-1:0] wdata;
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
    task read_data;
        output [WORD_LEN-1:0] rdata;
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        rdata = data;
        @(posedge clk);
    endtask

    // Task to wait for transaction completion by monitoring ss return to high
    task wait_transaction_done;
        // Wait for ss to go low (transaction start) if not already low
        if (ss !== 1'b0) begin
            @(negedge ss);
        end
        // Wait for ss to return high (transaction complete)
        @(posedge ss);
        // Allow a few cycles for internal state to settle
        repeat(2) @(posedge clk);
    endtask

    // Task to start a transaction with given parameters
    task start_transaction;
        input [2:0] presc;
        input [1:0] spimode;
        input lsb;
        input [WORD_LEN-1:0] txdata;
        prescaller = presc;
        mode = spimode;
        lsbfirst = lsb;
        write_data(txdata);
    endtask

    // Function to calculate expected prescdemux value
    function automatic [7:0] get_prescdemux;
        input [2:0] presc;
        case (presc)
            3'b000: get_prescdemux = 8'd1;
            3'b001: get_prescdemux = 8'd2;
            3'b010: get_prescdemux = 8'd4;
            3'b011: get_prescdemux = 8'd8;
            3'b100: get_prescdemux = 8'd16;
            3'b101: get_prescdemux = 8'd32;
            3'b110: get_prescdemux = 8'd64;
            3'b111: get_prescdemux = 8'd128;
            default: get_prescdemux = 8'd1;
        endcase
    endfunction

    // Function to calculate expected sck period in ns
    function automatic time get_expected_sck_period;
        input [2:0] presc;
        // sck period = 2 * prescdemux * clk_period
        // clk_period = 10ns
        get_expected_sck_period = 2 * get_prescdemux(presc) * 10ns;
    endfunction

    // Main test procedure
    initial begin
        // Local variables
        time sck_period;
        time sck_period1;
        time sck_period2;
        time prev_time;
        time sck_high_time;
        time sck_low_time;
        time expected_period;
        int sck_cycles;
        int i;
        logic [WORD_LEN-1:0] rdata;
        time periods[8];

        // Initialize
        reset_dut();

        // ============================================
        // Test 1: Verify prescaler counter increments and resets correctly
        // for prescaller=3'b000 (prescdemux=1)
        // ============================================
        $display("Test 1: prescaller=3'b000 (div=1) - sck period check");
        start_transaction(3'b000, 2'b00, 0, 8'hA5);
        @(negedge ss);

        // Measure sck period
        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b000);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 1: sck period mismatch for prescaller=3'b000. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 2: prescaller=3'b001 (prescdemux=2)
        // ============================================
        $display("Test 2: prescaller=3'b001 (div=2) - sck period check");
        start_transaction(3'b001, 2'b00, 0, 8'h5A);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b001);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 2: sck period mismatch for prescaller=3'b001. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 3: prescaller=3'b010 (prescdemux=4)
        // ============================================
        $display("Test 3: prescaller=3'b010 (div=4) - sck period check");
        start_transaction(3'b010, 2'b00, 0, 8'h33);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b010);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 3: sck period mismatch for prescaller=3'b010. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 4: prescaller=3'b011 (prescdemux=8)
        // ============================================
        $display("Test 4: prescaller=3'b011 (div=8) - sck period check");
        start_transaction(3'b011, 2'b00, 0, 8'h0F);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b011);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 4: sck period mismatch for prescaller=3'b011. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 5: prescaller=3'b100 (prescdemux=16)
        // ============================================
        $display("Test 5: prescaller=3'b100 (div=16) - sck period check");
        start_transaction(3'b100, 2'b00, 0, 8'hC3);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b100);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 5: sck period mismatch for prescaller=3'b100. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 6: prescaller=3'b101 (prescdemux=32)
        // ============================================
        $display("Test 6: prescaller=3'b101 (div=32) - sck period check");
        start_transaction(3'b101, 2'b00, 0, 8'h7E);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b101);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 6: sck period mismatch for prescaller=3'b101. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 7: prescaller=3'b110 (prescdemux=64)
        // ============================================
        $display("Test 7: prescaller=3'b110 (div=64) - sck period check");
        start_transaction(3'b110, 2'b00, 0, 8'h81);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b110);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 7: sck period mismatch for prescaller=3'b110. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 8: prescaller=3'b111 (prescdemux=128)
        // ============================================
        $display("Test 8: prescaller=3'b111 (div=128) - sck period check");
        start_transaction(3'b111, 2'b00, 0, 8'hFF);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b111);

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 8: sck period mismatch for prescaller=3'b111. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 9: Verify prescaler counter resets and increments SPI clock counter
        // by checking sck period consistency over multiple cycles
        // ============================================
        $display("Test 9: sck period consistency over multiple cycles for prescaller=3'b010 (div=4)");
        start_transaction(3'b010, 2'b00, 0, 8'hAA);
        @(negedge ss);

        // Wait for first sck edge
        @(posedge sck);
        prev_time = $time;
        expected_period = get_expected_sck_period(3'b010);

        // Measure period over 4 cycles
        for (i = 0; i < 4; i++) begin
            @(posedge sck);
            sck_period = $time - prev_time;
            prev_time = $time;
            if (sck_period != expected_period) begin
                $fatal(1, "FAIL: [REQ_06] Test 9: sck period %0d mismatch for prescaller=3'b010. Expected %0dns, got %0dns",
                       i, expected_period, sck_period);
            end
        end
        wait_transaction_done();

        // ============================================
        // Test 10: Verify prescaler counter behavior with different SPI modes
        // ============================================
        $display("Test 10a: prescaler counter with SPI mode 1 (CPOL=0, CPHA=1)");
        start_transaction(3'b011, 2'b01, 0, 8'h55);
        @(negedge ss);
        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b011);
        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 10a: sck period mismatch for mode 1. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        $display("Test 10b: prescaler counter with SPI mode 2 (CPOL=1, CPHA=0)");
        start_transaction(3'b011, 2'b10, 0, 8'h55);
        @(negedge ss);

        // For CPOL=1, sck should start high
        if (sck !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Test 10b: sck should be high with CPOL=1 at start of transaction");
        end

        @(negedge sck);
        prev_time = $time;
        @(negedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b011);
        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 10b: sck period mismatch for mode 2. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        $display("Test 10c: prescaler counter with SPI mode 3 (CPOL=1, CPHA=1)");
        start_transaction(3'b011, 2'b11, 0, 8'h55);
        @(negedge ss);

        // For CPOL=1, sck should start high
        if (sck !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Test 10c: sck should be high with CPOL=1 at start of transaction");
        end

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b011);
        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 10c: sck period mismatch for mode 3. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 11: Verify prescaler counter with LSB first
        // ============================================
        $display("Test 11: prescaler counter with LSB first");
        start_transaction(3'b100, 2'b00, 1, 8'h12);
        @(negedge ss);
        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b100);
        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 11: sck period mismatch with LSB first. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end
        wait_transaction_done();

        // ============================================
        // Test 12: Verify prescaler counter resets correctly between transactions
        // ============================================
        $display("Test 12: prescaler counter resets between transactions");
        // First transaction with prescaller=3'b010 (div=4)
        start_transaction(3'b010, 2'b00, 0, 8'h11);
        @(negedge ss);
        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period1 = $time - prev_time;
        wait_transaction_done();

        // Second transaction with prescaller=3'b011 (div=8)
        start_transaction(3'b011, 2'b00, 0, 8'h22);
        @(negedge ss);
        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period2 = $time - prev_time;
        wait_transaction_done();

        // Check that periods are different (prescaler changed)
        if (sck_period1 == sck_period2) begin
            $fatal(1, "FAIL: [REQ_06] Test 12: sck period did not change when prescaler changed between transactions");
        end

        // Check specific periods
        expected_period = get_expected_sck_period(3'b010);
        if (sck_period1 != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 12: First transaction sck period mismatch. Expected %0dns, got %0dns",
                   expected_period, sck_period1);
        end
        expected_period = get_expected_sck_period(3'b011);
        if (sck_period2 != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 12: Second transaction sck period mismatch. Expected %0dns, got %0dns",
                   expected_period, sck_period2);
        end

        // ============================================
        // Test 13: Verify correct number of sck cycles for WORD_LEN=8
        // ============================================
        $display("Test 13: Verify correct number of sck cycles for WORD_LEN=8");
        start_transaction(3'b001, 2'b00, 0, 8'h99);
        @(negedge ss);

        sck_cycles = 0;
        // Count sck cycles during transaction by monitoring ss
        while (ss === 1'b0) begin
            @(posedge sck);
            if (ss === 1'b0) begin
                sck_cycles++;
            end
        end

        // For WORD_LEN=8, we expect 8 sck cycles
        if (sck_cycles != 8) begin
            $fatal(1, "FAIL: [REQ_06] Test 13: Incorrect number of sck cycles. Expected 8, got %0d", sck_cycles);
        end

        // ============================================
        // Test 14: Verify prescaler counter with maximum prescaler value
        // and check that transaction still completes
        // ============================================
        $display("Test 14: Maximum prescaler (div=128) transaction completion");
        start_transaction(3'b111, 2'b00, 0, 8'h42);
        wait_transaction_done();

        // Transaction should complete successfully (ss returned high)
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Test 14: ss did not return high after transaction with maximum prescaler");
        end

        // ============================================
        // Test 15: Verify prescaler counter increments until prescdemux value
        // by checking sck timing for div=2 (prescaller=3'b001)
        // ============================================
        $display("Test 15: Detailed prescaler counter check for div=2");
        start_transaction(3'b001, 2'b00, 0, 8'h66);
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
            $fatal(1, "FAIL: [REQ_06] Test 15: sck high time mismatch for div=2. Expected 20ns, got %0dns", sck_high_time);
        end
        if (sck_low_time != 20) begin
            $fatal(1, "FAIL: [REQ_06] Test 15: sck low time mismatch for div=2. Expected 20ns, got %0dns", sck_low_time);
        end

        // ============================================
        // Test 16: Verify prescaler counter with SPI mode affecting sck (CPOL=1)
        // ============================================
        $display("Test 16: prescaler counter with CPOL=1 (mode 2)");
        start_transaction(3'b010, 2'b10, 0, 8'h77);
        @(negedge ss);

        // For CPOL=1, sck should start high
        if (sck !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Test 16: sck should be high with CPOL=1 at start of transaction");
        end

        @(negedge sck);
        prev_time = $time;
        @(negedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b010);

        wait_transaction_done();

        // Period should match expected for div=4
        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 16: sck period mismatch with CPOL=1. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end

        // ============================================
        // Test 17: Verify prescaler counter with CPHA=1 (mode 1)
        // ============================================
        $display("Test 17: prescaler counter with CPHA=1 (mode 1)");
        start_transaction(3'b010, 2'b01, 0, 8'h88);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period = $time - prev_time;
        expected_period = get_expected_sck_period(3'b010);

        wait_transaction_done();

        if (sck_period != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 17: sck period mismatch with CPHA=1. Expected %0dns, got %0dns",
                   expected_period, sck_period);
        end

        // ============================================
        // Test 18: Back-to-back transactions with different prescalers
        // ============================================
        $display("Test 18: Back-to-back transactions with different prescalers");
        // Transaction 1: prescaller=3'b001 (div=2)
        start_transaction(3'b001, 2'b00, 0, 8'h01);
        @(negedge ss);
        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period1 = $time - prev_time;
        wait_transaction_done();

        // Transaction 2: prescaller=3'b011 (div=8)
        start_transaction(3'b011, 2'b00, 0, 8'h02);
        @(negedge ss);
        @(posedge sck);
        prev_time = $time;
        @(posedge sck);
        sck_period2 = $time - prev_time;
        wait_transaction_done();

        expected_period = get_expected_sck_period(3'b001);
        if (sck_period1 != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 18: Transaction 1 sck period mismatch. Expected %0dns, got %0dns",
                   expected_period, sck_period1);
        end
        expected_period = get_expected_sck_period(3'b011);
        if (sck_period2 != expected_period) begin
            $fatal(1, "FAIL: [REQ_06] Test 18: Transaction 2 sck period mismatch. Expected %0dns, got %0dns",
                   expected_period, sck_period2);
        end

        // ============================================
        // Test 19: Verify prescaler counter during entire transaction
        // by checking sck timing consistency across all 8 cycles
        // ============================================
        $display("Test 19: sck timing consistency throughout transaction (div=4)");
        start_transaction(3'b010, 2'b00, 0, 8'hFF);
        @(negedge ss);

        // Measure all 8 sck periods
        @(posedge sck);
        prev_time = $time;
        expected_period = get_expected_sck_period(3'b010);

        for (i = 0; i < 8; i++) begin
            @(posedge sck);
            periods[i] = $time - prev_time;
            prev_time = $time;
        end

        wait_transaction_done();

        // All periods should match expected
        for (i = 0; i < 8; i++) begin
            if (periods[i] != expected_period) begin
                $fatal(1, "FAIL: [REQ_06] Test 19: sck period %0d mismatch. Expected %0dns, got %0dns",
                       i, expected_period, periods[i]);
            end
        end

        // ============================================
        // Test 20: Verify prescaler counter resets after each sck cycle
        // by checking that sck period is consistent for multiple cycles (div=8)
        // ============================================
        $display("Test 20: prescaler counter resets after each sck cycle (div=8)");
        start_transaction(3'b011, 2'b00, 0, 8'hAA);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        expected_period = get_expected_sck_period(3'b011);

        for (i = 0; i < 4; i++) begin
            @(posedge sck);
            periods[i] = $time - prev_time;
            prev_time = $time;
        end

        wait_transaction_done();

        // All periods should match expected for div=8
        for (i = 0; i < 4; i++) begin
            if (periods[i] != expected_period) begin
                $fatal(1, "FAIL: [REQ_06] Test 20: sck period %0d mismatch for div=8. Expected %0dns, got %0dns",
                       i, expected_period, periods[i]);
            end
        end

        // ============================================
        // Test 21: Verify prescaler counter increments until prescdemux value
        // by checking sck high/low symmetry for div=4
        // ============================================
        $display("Test 21: sck high/low symmetry for div=4");
        start_transaction(3'b010, 2'b00, 0, 8'hCC);
        @(negedge ss);

        // Measure high and low times of sck
        @(posedge sck);
        prev_time = $time;
        @(negedge sck);
        sck_high_time = $time - prev_time;
        prev_time = $time;
        @(posedge sck);
        sck_low_time = $time - prev_time;

        wait_transaction_done();

        // For div=4, prescaler counter counts 0,1,2,3 then resets
        // sck toggles every 4 cycles, so high=40ns, low=40ns
        if (sck_high_time != 40) begin
            $fatal(1, "FAIL: [REQ_06] Test 21: sck high time mismatch for div=4. Expected 40ns, got %0dns", sck_high_time);
        end
        if (sck_low_time != 40) begin
            $fatal(1, "FAIL: [REQ_06] Test 21: sck low time mismatch for div=4. Expected 40ns, got %0dns", sck_low_time);
        end

        // ============================================
        // Test 22: Verify prescaler counter with div=8 high/low times
        // ============================================
        $display("Test 22: sck high/low symmetry for div=8");
        start_transaction(3'b011, 2'b00, 0, 8'hDD);
        @(negedge ss);

        @(posedge sck);
        prev_time = $time;
        @(negedge sck);
        sck_high_time = $time - prev_time;
        prev_time = $time;
        @(posedge sck);
        sck_low_time = $time - prev_time;

        wait_transaction_done();

        // For div=8, high=80ns, low=80ns
        if (sck_high_time != 80) begin
            $fatal(1, "FAIL: [REQ_06] Test 22: sck high time mismatch for div=8. Expected 80ns, got %0dns", sck_high_time);
        end
        if (sck_low_time != 80) begin
            $fatal(1, "FAIL: [REQ_06] Test 22: sck low time mismatch for div=8. Expected 80ns, got %0dns", sck_low_time);
        end

        // All tests passed
        $display("PASS: [REQ_06]");
        $finish;
    end

endmodule
