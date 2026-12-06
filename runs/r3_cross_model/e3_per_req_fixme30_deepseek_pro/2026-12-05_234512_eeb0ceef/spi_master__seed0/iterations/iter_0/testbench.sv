`timescale 1ns/1ps

// ===== Requirement Group: REQ_02 =====
module tb_REQ_02;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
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
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // Test variables
    logic [WORD_LEN-1:0] test_data;
    logic [2:0] test_prescaler;
    logic prev_buffempty;
    logic prev_charreceived;
    integer i;

    // Task to perform a reset
    task automatic do_reset();
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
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
    task automatic write_data(input logic [WORD_LEN-1:0] wdata, input logic [2:0] wprescaler);
        // Drive data and prescaler
        data_oe = 1;
        data_drive = wdata;
        prescaller = wprescaler;
        // Assert wr
        wr = 1;
        @(posedge clk);
        wr = 0;
        @(posedge clk);
        // Release data bus
        data_oe = 0;
        data_drive = 0;
    endtask

    // Task to wait for buffempty to go low (buffer becomes full)
    task automatic wait_buffer_full();
        int timeout = 1000;
        while (buffempty !== 1'b0 && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Timeout waiting for buffempty to go low"); end
        end
    endtask

    // Task to wait for charreceived to toggle
    task automatic wait_charreceived_toggle();
        int timeout = 10000;
        logic prev;
        prev = charreceived;
        while (charreceived === prev && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Timeout waiting for charreceived toggle"); end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_02 test: Write when buffer empty");

        // Initialize
        do_reset();

        // After reset, buffempty should be high (buffer empty)
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After reset, buffempty should be 1, got %b", buffempty); end
        end

        // Test 1: Basic write when empty
        $display("Test 1: Basic write when buffer empty");
        test_data = 8'hA5;
        test_prescaler = 3'b101;
        prev_buffempty = buffempty;
        prev_charreceived = charreceived;

        // Perform write
        write_data(test_data, test_prescaler);

        // After write, buffempty should go low (buffer full)
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After write, buffempty should be 0, got %b", buffempty); end
        end

        // senderr should not be asserted
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After valid write, senderr should be 0, got %b", senderr); end
        end

        // Wait for transmission to complete (charreceived toggles)
        wait_charreceived_toggle();

        // After transmission, buffempty should go high again
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After transmission complete, buffempty should be 1, got %b", buffempty); end
        end

        $display("Test 1 PASSED");

        // Test 2: Write with different data and prescaler values
        $display("Test 2: Write with different data and prescaler");
        test_data = 8'h3C;
        test_prescaler = 3'b010;

        // Perform write
        write_data(test_data, test_prescaler);

        // Check buffempty goes low
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test2: After write, buffempty should be 0, got %b", buffempty); end
        end

        // senderr should not be asserted
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test2: After valid write, senderr should be 0, got %b", senderr); end
        end

        // Wait for transmission to complete
        wait_charreceived_toggle();

        // After transmission, buffempty should go high again
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test2: After transmission complete, buffempty should be 1, got %b", buffempty); end
        end

        $display("Test 2 PASSED");

        // Test 3: Multiple consecutive writes
        $display("Test 3: Multiple consecutive writes");
        for (i = 0; i < 3; i++) begin
            test_data = 8'h10 + i;
            test_prescaler = 3'b011 + i;

            // Perform write
            write_data(test_data, test_prescaler);

            // Check buffempty goes low
            if (buffempty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test3 write %0d: After write, buffempty should be 0, got %b", i, buffempty); end
            end

            // senderr should not be asserted
            if (senderr !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test3 write %0d: After valid write, senderr should be 0, got %b", i, senderr); end
            end

            // Wait for transmission to complete
            wait_charreceived_toggle();

            // After transmission, buffempty should go high again
            if (buffempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test3 write %0d: After transmission complete, buffempty should be 1, got %b", i, buffempty); end
            end
        end

        $display("Test 3 PASSED");

        // Test 4: Write with all prescaler values
        $display("Test 4: Write with all prescaler values");
        for (i = 0; i < 8; i++) begin
            test_data = 8'hAA;
            test_prescaler = i[2:0];

            // Perform write
            write_data(test_data, test_prescaler);

            // Check buffempty goes low
            if (buffempty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test4 prescaler %0d: After write, buffempty should be 0, got %b", i, buffempty); end
            end

            // senderr should not be asserted
            if (senderr !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test4 prescaler %0d: After valid write, senderr should be 0, got %b", i, senderr); end
            end

            // Wait for transmission to complete
            wait_charreceived_toggle();

            // After transmission, buffempty should go high again
            if (buffempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test4 prescaler %0d: After transmission complete, buffempty should be 1, got %b", i, buffempty); end
            end
        end

        $display("Test 4 PASSED");

        // Test 5: Write with boundary data values
        $display("Test 5: Write with boundary data values");
        // All zeros
        test_data = 8'h00;
        test_prescaler = 3'b000;
        write_data(test_data, test_prescaler);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test5 zeros: After write, buffempty should be 0, got %b", buffempty); end
        end
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test5 zeros: After valid write, senderr should be 0, got %b", senderr); end
        end
        wait_charreceived_toggle();
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test5 zeros: After transmission complete, buffempty should be 1, got %b", buffempty); end
        end

        // All ones
        test_data = 8'hFF;
        test_prescaler = 3'b111;
        write_data(test_data, test_prescaler);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test5 ones: After write, buffempty should be 0, got %b", buffempty); end
        end
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test5 ones: After valid write, senderr should be 0, got %b", senderr); end
        end
        wait_charreceived_toggle();
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test5 ones: After transmission complete, buffempty should be 1, got %b", buffempty); end
        end

        $display("Test 5 PASSED");

        // Test 6: Verify that prescaler value is stored correctly
        // We can indirectly verify by checking that transmission time varies with prescaler
        $display("Test 6: Verify prescaler storage via transmission timing");
        begin
            int count_fast, count_slow;
            logic prev_charrec;

            // Fast prescaler (small division)
            test_data = 8'h55;
            test_prescaler = 3'b000;  // Minimum division
            write_data(test_data, test_prescaler);
            if (buffempty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test6 fast: After write, buffempty should be 0, got %b", buffempty); end
            end
            // Count cycles until charreceived toggles
            prev_charrec = charreceived;
            count_fast = 0;
            while (charreceived === prev_charrec && count_fast < 10000) begin
                @(posedge clk);
                count_fast++;
            end
            if (count_fast >= 10000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test6 fast: Timeout waiting for charreceived"); end
            end
            // Wait for buffer to empty
            wait_charreceived_toggle(); // Wait for next toggle (transmission complete)
            if (buffempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test6 fast: After transmission, buffempty should be 1, got %b", buffempty); end
            end

            // Slow prescaler (large division)
            test_data = 8'h55;
            test_prescaler = 3'b111;  // Maximum division
            write_data(test_data, test_prescaler);
            if (buffempty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test6 slow: After write, buffempty should be 0, got %b", buffempty); end
            end
            // Count cycles until charreceived toggles
            prev_charrec = charreceived;
            count_slow = 0;
            while (charreceived === prev_charrec && count_slow < 10000) begin
                @(posedge clk);
                count_slow++;
            end
            if (count_slow >= 10000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test6 slow: Timeout waiting for charreceived"); end
            end
            // Wait for buffer to empty
            wait_charreceived_toggle();
            if (buffempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test6 slow: After transmission, buffempty should be 1, got %b", buffempty); end
            end

            // Slow prescaler should take more cycles than fast prescaler
            if (count_slow <= count_fast) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Test6: Slow prescaler (%0d cycles) should take more cycles than fast prescaler (%0d cycles)", count_slow, count_fast); end
            end
        end

        $display("Test 6 PASSED");

        // All tests passed
        $display("PASS: [REQ_02]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_03 =====
module tb_REQ_03;
    reg __req_done = 1'b0;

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
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        res_senderr <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for transmission completion
    task automatic wait_for_idle();
        // Wait until ss goes high and state returns to idle
        // We monitor ss to detect end of transaction
        while (ss === 1'b0) begin
            @(posedge clk);
        end
        // Extra cycle for state machine to settle
        @(posedge clk);
    endtask

    // Task to clear senderr via res_senderr
    task automatic clear_senderr();
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
    endtask

    // Initial block for test execution
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: write_when_full
        // Description: A send error is asserted when a write is attempted
        // while the input buffer is not empty.
        // ============================================
        $display("Test 1: write_when_full");

        // Verify initial state: buffempty should be high, senderr low
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] After reset, buffempty should be 1, got %b", buffempty); end
        end
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] After reset, senderr should be 0, got %b", senderr); end
        end

        // Write first data byte
        write_data(8'hA5);

        // After write, buffempty should go low (buffer full)
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] After first write, buffempty should be 0, got %b", buffempty); end
        end

        // Attempt second write while buffer is full - should trigger senderr
        write_data(8'h5A);

        // Check senderr is asserted
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] Write when full should assert senderr, got %b", senderr); end
        end

        $display("Test 1 PASSED: senderr asserted on write when full");

        // ============================================
        // Test 2: clear_error
        // Description: senderr is cleared when res_senderr is asserted.
        // ============================================
        $display("Test 2: clear_error");

        // Verify senderr is still asserted from previous test
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should still be 1 before clear, got %b", senderr); end
        end

        // Assert res_senderr to clear the error
        clear_senderr();

        // Check senderr is deasserted
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should be 0 after res_senderr, got %b", senderr); end
        end

        $display("Test 2 PASSED: senderr cleared by res_senderr");

        // ============================================
        // Test 3: reset_clear_error
        // Description: senderr is cleared on reset.
        // ============================================
        $display("Test 3: reset_clear_error");

        // First, trigger senderr again
        // Wait for current transmission to complete
        wait_for_idle();

        // Write first data
        write_data(8'h3C);

        // Attempt second write while buffer is full
        write_data(8'hC3);

        // Verify senderr is asserted
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should be 1 before reset test, got %b", senderr); end
        end

        // Apply reset
        apply_reset();

        // Check senderr is cleared after reset
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should be 0 after reset, got %b", senderr); end
        end

        $display("Test 3 PASSED: senderr cleared by reset");

        // ============================================
        // Test 4: Verify senderr stays low after normal write
        // ============================================
        $display("Test 4: senderr stays low after normal write");

        // After reset, write a single byte
        write_data(8'hFF);

        // Check senderr is not asserted
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should be 0 after normal write, got %b", senderr); end
        end

        $display("Test 4 PASSED: senderr not asserted on normal write");

        // ============================================
        // Test 5: Multiple write attempts while full
        // ============================================
        $display("Test 5: Multiple write attempts while full");

        // Attempt another write while buffer is still full
        write_data(8'h11);

        // Check senderr is asserted
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should be 1 on second write while full, got %b", senderr); end
        end

        // Attempt yet another write - senderr should stay asserted
        write_data(8'h22);

        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should remain 1 on third write while full, got %b", senderr); end
        end

        $display("Test 5 PASSED: senderr remains asserted on repeated writes while full");

        // ============================================
        // Test 6: senderr cleared by res_senderr during busy transmission
        // ============================================
        $display("Test 6: clear senderr during busy transmission");

        // Clear senderr while transmission is ongoing
        clear_senderr();

        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] senderr should be 0 after res_senderr during busy, got %b", senderr); end
        end

        $display("Test 6 PASSED: senderr cleared by res_senderr during busy");

        // All tests passed
        $display("PASS: [REQ_03]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_05 =====
module tb_REQ_05;
    reg __req_done = 1'b0;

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
    always #5 clk = ~clk;

    // Task to perform a reset
    task automatic do_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        prescaller <= 3'b000;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        res_senderr <= 1'b0;
        miso <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to configure SPI parameters
    task automatic configure_spi(
        input [2:0] presc,
        input lsb,
        input [1:0] spi_mode
    );
        prescaller <= presc;
        lsbfirst <= lsb;
        mode <= spi_mode;
    endtask

    // Task to check that DUT transitions to busy and asserts SS
    task automatic check_busy_and_ss();
        // Wait a couple of clock cycles for state transition
        @(posedge clk);
        @(posedge clk);
        if (dut.state !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] DUT did not transition to busy state"); end
        end
        if (ss !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Slave select (ss) not asserted (low) when busy"); end
        end
    endtask

    // Task to check first MOSI bit based on mode and bit order
    task automatic check_first_mosi_bit(
        input [WORD_LEN-1:0] sent_data,
        input lsb,
        input [1:0] spi_mode
    );
        logic expected_mosi;
        // Determine expected first MOSI bit
        if (lsb) begin
            expected_mosi = sent_data[0];
        end else begin
            expected_mosi = sent_data[WORD_LEN-1];
        end

        // For mode 0 and mode 1: first bit is set before first SCK edge
        // For mode 2 and mode 3: first bit is set before first SCK edge as well
        // (MOSI is driven when SS is asserted, before SCK toggles)
        // Wait for SS assertion and check MOSI
        @(negedge ss);
        // Small delay to allow MOSI to settle
        #1;
        if (mosi !== expected_mosi) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] First MOSI bit mismatch. Expected %b, got %b (lsb=%b, mode=%b)",
                   expected_mosi, mosi, lsb, spi_mode); end
        end
    endtask

    // Task to verify prescaler, bit order, and mode are captured
    task automatic check_captured_config(
        input [2:0] expected_presc,
        input expected_lsb,
        input [1:0] expected_mode
    );
        // Check internal signals of DUT
        if (dut.prescallerbuff !== expected_presc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Prescaler not captured correctly. Expected %0d, got %0d",
                   expected_presc, dut.prescallerbuff); end
        end
        if (dut.lsbfirstint !== expected_lsb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] LSB first not captured correctly. Expected %b, got %b",
                   expected_lsb, dut.lsbfirstint); end
        end
        if (dut.modeint !== expected_mode) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Mode not captured correctly. Expected %b, got %b",
                   expected_mode, dut.modeint); end
        end
    endtask

    // Task to verify shift register is loaded with input buffer data
    task automatic check_shift_reg_loaded(
        input [WORD_LEN-1:0] expected_data
    );
        if (dut.shift_reg_out !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Shift register not loaded with input buffer data. Expected %h, got %h",
                   expected_data, dut.shift_reg_out); end
        end
    endtask

    // Test scenario runner
    task automatic test_scenario(
        input string scenario_name,
        input [WORD_LEN-1:0] test_data,
        input [2:0] presc,
        input lsb,
        input [1:0] spi_mode
    );
        $display("Running scenario: %s", scenario_name);

        // Reset DUT
        do_reset();

        // Verify idle state
        if (dut.state !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] DUT not in idle state after reset"); end
        end

        // Configure SPI parameters
        configure_spi(presc, lsb, spi_mode);

        // Write data to trigger transmission
        write_data(test_data);

        // Check that DUT transitions to busy and asserts SS
        check_busy_and_ss();

        // Check that prescaler, bit order, and mode are captured
        check_captured_config(presc, lsb, spi_mode);

        // Check that shift register is loaded with input buffer data
        check_shift_reg_loaded(test_data);

        // Check first MOSI bit
        check_first_mosi_bit(test_data, lsb, spi_mode);

        $display("Scenario %s PASSED", scenario_name);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        miso = 1'b1;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Test all scenarios
        // Scenario: idle_with_data (mode 0, MSB first)
        test_scenario("idle_with_data_mode0_msb", 8'hA5, 3'b001, 1'b0, 2'b00);

        // Scenario: mode_0_msb_first
        test_scenario("mode_0_msb_first", 8'h5A, 3'b010, 1'b0, 2'b00);

        // Scenario: mode_0_lsb_first
        test_scenario("mode_0_lsb_first", 8'h3C, 3'b011, 1'b1, 2'b00);

        // Scenario: mode_1_msb_first
        test_scenario("mode_1_msb_first", 8'hC3, 3'b100, 1'b0, 2'b01);

        // Scenario: mode_1_lsb_first
        test_scenario("mode_1_lsb_first", 8'h99, 3'b101, 1'b1, 2'b01);

        // Scenario: mode_2_msb_first
        test_scenario("mode_2_msb_first", 8'h66, 3'b110, 1'b0, 2'b10);

        // Scenario: mode_2_lsb_first
        test_scenario("mode_2_lsb_first", 8'h18, 3'b111, 1'b1, 2'b10);

        // Scenario: mode_3_msb_first
        test_scenario("mode_3_msb_first", 8'h81, 3'b001, 1'b0, 2'b11);

        // Scenario: mode_3_lsb_first
        test_scenario("mode_3_lsb_first", 8'h7E, 3'b010, 1'b1, 2'b11);

        // All tests passed
        $display("PASS: [REQ_05]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_08 =====
module tb_REQ_08;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
                            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MOSI bit mismatch at bit %0d. Expected %b, got %b", bit_count, expected_bit, mosi); end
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
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] charreceived did not toggle after word completion"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] charreceived did not change after word completion"); end
        end
        prev_charreceived <= charreceived;
        // Read data and verify
        read_data(received_data);
        if (received_data !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Received data mismatch. Expected 8'hFF, got 8'h%02X", received_data); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted after word completion with no more data"); end
        end
        // Module should return to idle (buffempty should be 1 after read)
        read_data(received_data);
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Buffer not empty after reading received data"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS did not stay low/restart for queued data"); end
        end
        wait_for_ss_high();

        // Read both received data
        read_data(received_data);
        if (received_data !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] First received data mismatch. Expected 8'hAA, got 8'h%02X", received_data); end
        end
        read_data(received_data);
        if (received_data !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Second received data mismatch. Expected 8'h55, got 8'h%02X", received_data); end
        end
        $display("test_word_complete_queued_data completed.");
    endtask

endmodule

// ===== Requirement Group: REQ_11 =====
// Self-checking testbench for spi_master
// Focused on REQ_11: SPI clock output generation with CPOL inversion
// Tests CPOL=0 and CPOL=1 scenarios

module tb_REQ_11;
    reg __req_done = 1'b0;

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
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // Clock generation: 100MHz (10ns period)
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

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

    // Internal tracking variables
    logic [7:0] prescdemux_expected;
    logic sck_expected;
    logic sck_prev;
    integer sck_toggle_count;
    integer bit_count;
    logic transaction_active;
    logic cpol;
    logic cpha;
    logic [7:0] prescaller_cnt_tracker;
    logic sckint_tracker;

    // Task to reset DUT
    task automatic reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        transaction_active = 0;
        sck_prev = 0;
        sck_toggle_count = 0;
        bit_count = 0;
        prescaller_cnt_tracker = 0;
        sckint_tracker = 0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            #1;
        end
        // Drive data and assert wr
        data_oe = 1;
        data_drive = value;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_oe = 0;
        @(posedge clk);
        #1;
    endtask

    // Task to wait for transaction to complete
    task automatic wait_transaction_done();
        // Wait for ss to go low (transaction start)
        while (ss !== 1'b0) begin
            @(posedge clk);
            #1;
        end
        // Wait for ss to go high (transaction end)
        while (ss !== 1'b1) begin
            @(posedge clk);
            #1;
        end
        // Extra cycle for charreceived
        @(posedge clk);
        #1;
    endtask

    // Function to compute expected prescaler demux value
    function automatic [7:0] compute_prescdemux(input [2:0] p);
        case (p)
            3'b000: compute_prescdemux = 8'd1;
            3'b001: compute_prescdemux = 8'd2;
            3'b010: compute_prescdemux = 8'd4;
            3'b011: compute_prescdemux = 8'd8;
            3'b100: compute_prescdemux = 8'd16;
            3'b101: compute_prescdemux = 8'd32;
            3'b110: compute_prescdemux = 8'd64;
            3'b111: compute_prescdemux = 8'd128;
            default: compute_prescdemux = 8'd1;
        endcase
    endfunction

    // Task to verify SCK behavior for a given mode
    task automatic verify_sck_behavior(
        input [1:0] test_mode,
        input [2:0] test_prescaller,
        input string test_name
    );
        logic expected_cpol;
        logic expected_cpha;
        logic [7:0] expected_prescdemux;
        integer half_period;
        integer sck_rise_count;
        integer sck_fall_count;
        integer total_edges;
        logic sck_local_prev;
        logic sck_local_curr;
        integer edge_index;
        logic [7:0] expected_sck_pattern [0:31]; // Store expected SCK values at each edge
        integer expected_edge_count;
        integer i;
        logic sck_idle_level;

        $display("Running test: %s (mode=%b, prescaller=%b)", test_name, test_mode, test_prescaller);

        // Reset and configure
        reset_dut();
        mode = test_mode;
        prescaller = test_prescaller;
        lsbfirst = 0; // MSB first for simplicity
        miso = 0;

        expected_cpol = test_mode[1];
        expected_cpha = test_mode[0];
        expected_prescdemux = compute_prescdemux(test_prescaller);
        half_period = expected_prescdemux;

        // Determine idle SCK level based on CPOL
        sck_idle_level = expected_cpol;

        // Wait a few cycles and check idle SCK level
        repeat(5) @(posedge clk);
        #1;
        if (sck !== sck_idle_level) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - Idle SCK level mismatch. Expected %b, got %b (CPOL=%b)",
                   test_name, sck_idle_level, sck, expected_cpol); end
        end

        // Start a transaction
        write_data(8'hA5);

        // Wait for SS to go low
        while (ss !== 1'b0) begin
            @(posedge clk);
            #1;
        end

        // Now monitor SCK during the transaction
        sck_local_prev = sck;
        sck_rise_count = 0;
        sck_fall_count = 0;
        total_edges = 0;
        edge_index = 0;

        // Monitor SCK edges until SS goes high
        while (ss !== 1'b1) begin
            @(posedge clk);
            #1;
            sck_local_curr = sck;
            if (sck_local_curr !== sck_local_prev) begin
                // Edge detected
                if (sck_local_curr === 1'b1 && sck_local_prev === 1'b0) begin
                    sck_rise_count++;
                end else if (sck_local_curr === 1'b0 && sck_local_prev === 1'b1) begin
                    sck_fall_count++;
                end
                total_edges++;
                if (edge_index < 32) begin
                    expected_sck_pattern[edge_index] = sck_local_curr;
                    edge_index++;
                end
                sck_local_prev = sck_local_curr;
            end
        end

        // After SS goes high, check that SCK returns to idle level
        @(posedge clk);
        #1;
        if (sck !== sck_idle_level) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - SCK did not return to idle level after transaction. Expected %b, got %b",
                   test_name, sck_idle_level, sck); end
        end

        // Verify we saw the expected number of SCK edges
        // For 8-bit transfer, we expect 16 edges (8 rising, 8 falling) or 16/8 depending on CPHA
        // CPHA=0: SCK toggles 16 times (8 full cycles) during data transfer
        // CPHA=1: SCK toggles 16 times as well, but phase shifted
        // Total edges should be 16 for 8-bit word
        if (total_edges !== 16) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - Unexpected number of SCK edges. Expected 16, got %d",
                   test_name, total_edges); end
        end

        // Verify SCK polarity: For CPOL=0, SCK should be low when idle, high in middle of bit
        // For CPOL=1, SCK should be high when idle, low in middle of bit
        // The first edge after SS goes low depends on CPHA and CPOL
        // CPOL=0, CPHA=0: First edge is rising (0->1)
        // CPOL=0, CPHA=1: First edge is rising (0->1) after first bit setup
        // CPOL=1, CPHA=0: First edge is falling (1->0)
        // CPOL=1, CPHA=1: First edge is falling (1->0) after first bit setup

        if (edge_index > 0) begin
            logic expected_first_edge;
            if (expected_cpol == 1'b0) begin
                // CPOL=0: idle is low, first edge should be rising
                expected_first_edge = 1'b1;
            end else begin
                // CPOL=1: idle is high, first edge should be falling
                expected_first_edge = 1'b0;
            end

            if (expected_sck_pattern[0] !== expected_first_edge) begin
                begin if (!__req_done) $fatal(1, "FAIL: %s - First SCK edge polarity incorrect. Expected %b, got %b (CPOL=%b)",
                       test_name, expected_first_edge, expected_sck_pattern[0], expected_cpol); end
            end
        end

        // Verify that SCK toggles correctly: edges should alternate
        for (i = 1; i < edge_index; i++) begin
            if (expected_sck_pattern[i] === expected_sck_pattern[i-1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: %s - SCK did not toggle at edge %d. Previous=%b, Current=%b",
                       test_name, i, expected_sck_pattern[i-1], expected_sck_pattern[i]); end
            end
        end

        // Verify SCK period matches prescaler setting
        // The half-period should be approximately prescdemux * clk_period
        // We'll check by counting cycles between edges
        // This is a simplified check - detailed timing verification would require more complex monitoring

        $display("PASS: %s - SCK behavior verified (edges=%d, idle=%b)", test_name, total_edges, sck_idle_level);
    endtask

    // Main test sequence
    initial begin
        $display("============================================");
        $display("SPI Master Testbench - REQ_11: SCK CPOL Test");
        $display("============================================");

        // Test 1: CPOL=0, CPHA=0, prescaler=0 (div by 1)
        verify_sck_behavior(2'b00, 3'b000, "CPOL0_CPHA0_PRE1");

        // Test 2: CPOL=0, CPHA=1, prescaler=0
        verify_sck_behavior(2'b01, 3'b000, "CPOL0_CPHA1_PRE1");

        // Test 3: CPOL=1, CPHA=0, prescaler=0
        verify_sck_behavior(2'b10, 3'b000, "CPOL1_CPHA0_PRE1");

        // Test 4: CPOL=1, CPHA=1, prescaler=0
        verify_sck_behavior(2'b11, 3'b000, "CPOL1_CPHA1_PRE1");

        // Test 5: CPOL=0 with different prescaler (div by 2)
        verify_sck_behavior(2'b00, 3'b001, "CPOL0_CPHA0_PRE2");

        // Test 6: CPOL=1 with different prescaler (div by 2)
        verify_sck_behavior(2'b10, 3'b001, "CPOL1_CPHA0_PRE2");

        // Test 7: CPOL=0 with prescaler=4 (div by 8)
        verify_sck_behavior(2'b00, 3'b011, "CPOL0_CPHA0_PRE8");

        // Test 8: CPOL=1 with prescaler=4 (div by 8)
        verify_sck_behavior(2'b10, 3'b011, "CPOL1_CPHA0_PRE8");

        // Test 9: Verify SCK idle level changes immediately when mode changes (no transaction)
        begin
            $display("Running test: CPOL_IDLE_CHANGE");
            reset_dut();
            mode = 2'b00; // CPOL=0
            prescaller = 3'b000;
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: CPOL_IDLE_CHANGE - SCK idle should be 0 for CPOL=0, got %b", sck); end
            end

            // Change to CPOL=1
            mode = 2'b10; // CPOL=1
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: CPOL_IDLE_CHANGE - SCK idle should be 1 for CPOL=1, got %b", sck); end
            end

            // Change back to CPOL=0
            mode = 2'b00;
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: CPOL_IDLE_CHANGE - SCK idle should be 0 after switching back to CPOL=0, got %b", sck); end
            end
            $display("PASS: CPOL_IDLE_CHANGE - SCK idle level tracks CPOL changes");
        end

        // Test 10: Multiple transactions with CPOL=1 to ensure consistent behavior
        begin
            $display("Running test: CPOL1_MULTI_XFER");
            reset_dut();
            mode = 2'b10; // CPOL=1, CPHA=0
            prescaller = 3'b000;
            lsbfirst = 0;
            miso = 0;

            // Check idle level
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: CPOL1_MULTI_XFER - Initial idle SCK should be 1, got %b", sck); end
            end

            // Perform first transaction
            write_data(8'h55);
            wait_transaction_done();

            // Check idle level after transaction
            @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: CPOL1_MULTI_XFER - SCK idle should be 1 after first transaction, got %b", sck); end
            end

            // Perform second transaction
            write_data(8'hAA);
            wait_transaction_done();

            // Check idle level after second transaction
            @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: CPOL1_MULTI_XFER - SCK idle should be 1 after second transaction, got %b", sck); end
            end

            $display("PASS: CPOL1_MULTI_XFER - SCK maintains CPOL=1 idle level across multiple transactions");
        end

        // Test 11: Verify SCK inversion relationship between CPOL=0 and CPOL=1
        begin
            logic [7:0] sck_cpol0_values [0:63];
            logic [7:0] sck_cpol1_values [0:63];
            integer sample_count;
            integer j;

            $display("Running test: CPOL_INVERSION_CHECK");

            // Capture SCK for CPOL=0 transaction
            reset_dut();
            mode = 2'b00; // CPOL=0, CPHA=0
            prescaller = 3'b000;
            lsbfirst = 0;
            miso = 0;

            write_data(8'h33);
            while (ss !== 1'b0) @(posedge clk);
            #1;

            sample_count = 0;
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol0_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end
            // Capture remaining until SS high
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol0_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end

            // Capture SCK for CPOL=1 transaction
            reset_dut();
            mode = 2'b10; // CPOL=1, CPHA=0
            prescaller = 3'b000;
            lsbfirst = 0;
            miso = 0;

            write_data(8'h33);
            while (ss !== 1'b0) @(posedge clk);
            #1;

            sample_count = 0;
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol1_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol1_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end

            // Verify inversion: sck_cpol1 should be ~sck_cpol0 at each point
            // Allow for initial idle difference
            for (j = 0; j < sample_count; j++) begin
                if (sck_cpol1_values[j] !== ~sck_cpol0_values[j]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: CPOL_INVERSION_CHECK - SCK inversion mismatch at sample %d. CPOL0=%b, CPOL1=%b",
                           j, sck_cpol0_values[j], sck_cpol1_values[j]); end
                end
            end
            $display("PASS: CPOL_INVERSION_CHECK - SCK is properly inverted between CPOL=0 and CPOL=1");
        end

        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: Timeout - Simulation did not complete within expected time"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_02 u_REQ_02();
    tb_REQ_03 u_REQ_03();
    tb_REQ_05 u_REQ_05();
    tb_REQ_08 u_REQ_08();
    tb_REQ_11 u_REQ_11();

    initial begin
        wait (u_REQ_02.__req_done && u_REQ_03.__req_done && u_REQ_05.__req_done && u_REQ_08.__req_done && u_REQ_11.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
