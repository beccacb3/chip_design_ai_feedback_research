module tb_REQ_02;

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
    // Returns after the write has been sampled and outputs have settled
    task automatic write_data(input logic [WORD_LEN-1:0] wdata, input logic [2:0] wprescaler);
        // Drive data and prescaler on negedge to avoid races
        @(negedge clk);
        data_oe = 1;
        data_drive = wdata;
        prescaller = wprescaler;
        wr = 1;
        @(negedge clk);
        wr = 0;
        @(negedge clk);
        // Release data bus
        data_oe = 0;
        data_drive = 0;
        // Wait one more negedge for outputs to settle
        @(negedge clk);
    endtask

    // Task to wait for buffempty to go low (buffer becomes full)
    task automatic wait_buffer_full();
        int timeout = 10000;
        while (buffempty !== 1'b0 && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_02] Timeout waiting for buffempty to go low");
        end
    endtask

    // Task to wait for charreceived to toggle
    task automatic wait_charreceived_toggle();
        int timeout = 100000;
        logic prev;
        prev = charreceived;
        while (charreceived === prev && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_02] Timeout waiting for charreceived toggle");
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_02 test: Write when buffer empty");

        // Initialize
        do_reset();

        // After reset, buffempty should be high (buffer empty)
        @(negedge clk);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After reset, buffempty should be 1, got %b", buffempty);
        end

        // Test 1: Basic write when empty
        $display("Test 1: Basic write when buffer empty");
        test_data = 8'hA5;
        test_prescaler = 3'b101;

        // Perform write
        write_data(test_data, test_prescaler);

        // After write, buffempty should go low (buffer full)
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write, buffempty should be 0, got %b", buffempty);
        end

        // senderr should not be asserted
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After valid write, senderr should be 0, got %b", senderr);
        end

        // Wait for transmission to complete (charreceived toggles)
        wait_charreceived_toggle();

        // After transmission, buffempty should go high again
        @(negedge clk);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After transmission complete, buffempty should be 1, got %b", buffempty);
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
            $fatal(1, "FAIL: [REQ_02] Test2: After write, buffempty should be 0, got %b", buffempty);
        end

        // senderr should not be asserted
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] Test2: After valid write, senderr should be 0, got %b", senderr);
        end

        // Wait for transmission to complete
        wait_charreceived_toggle();

        // After transmission, buffempty should go high again
        @(negedge clk);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] Test2: After transmission complete, buffempty should be 1, got %b", buffempty);
        end

        $display("Test 2 PASSED");

        // Test 3: Multiple consecutive writes
        $display("Test 3: Multiple consecutive writes");
        for (i = 0; i < 3; i++) begin
            test_data = 8'h10 + i[7:0];
            test_prescaler = 3'b011 + i[2:0];

            // Perform write
            write_data(test_data, test_prescaler);

            // Check buffempty goes low
            if (buffempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_02] Test3 write %0d: After write, buffempty should be 0, got %b", i, buffempty);
            end

            // senderr should not be asserted
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_02] Test3 write %0d: After valid write, senderr should be 0, got %b", i, senderr);
            end

            // Wait for transmission to complete
            wait_charreceived_toggle();

            // After transmission, buffempty should go high again
            @(negedge clk);
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_02] Test3 write %0d: After transmission complete, buffempty should be 1, got %b", i, buffempty);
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
                $fatal(1, "FAIL: [REQ_02] Test4 prescaler %0d: After write, buffempty should be 0, got %b", i, buffempty);
            end

            // senderr should not be asserted
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_02] Test4 prescaler %0d: After valid write, senderr should be 0, got %b", i, senderr);
            end

            // Wait for transmission to complete
            wait_charreceived_toggle();

            // After transmission, buffempty should go high again
            @(negedge clk);
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_02] Test4 prescaler %0d: After transmission complete, buffempty should be 1, got %b", i, buffempty);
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
            $fatal(1, "FAIL: [REQ_02] Test5 zeros: After write, buffempty should be 0, got %b", buffempty);
        end
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] Test5 zeros: After valid write, senderr should be 0, got %b", senderr);
        end
        wait_charreceived_toggle();
        @(negedge clk);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] Test5 zeros: After transmission complete, buffempty should be 1, got %b", buffempty);
        end

        // All ones
        test_data = 8'hFF;
        test_prescaler = 3'b111;
        write_data(test_data, test_prescaler);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] Test5 ones: After write, buffempty should be 0, got %b", buffempty);
        end
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] Test5 ones: After valid write, senderr should be 0, got %b", senderr);
        end
        wait_charreceived_toggle();
        @(negedge clk);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] Test5 ones: After transmission complete, buffempty should be 1, got %b", buffempty);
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
                $fatal(1, "FAIL: [REQ_02] Test6 fast: After write, buffempty should be 0, got %b", buffempty);
            end
            // Count cycles until charreceived toggles
            prev_charrec = charreceived;
            count_fast = 0;
            while (charreceived === prev_charrec && count_fast < 100000) begin
                @(posedge clk);
                count_fast++;
            end
            if (count_fast >= 100000) begin
                $fatal(1, "FAIL: [REQ_02] Test6 fast: Timeout waiting for charreceived");
            end
            // Wait for buffer to empty (charreceived toggles again at end of transmission)
            wait_charreceived_toggle();
            @(negedge clk);
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_02] Test6 fast: After transmission, buffempty should be 1, got %b", buffempty);
            end

            // Slow prescaler (large division)
            test_data = 8'h55;
            test_prescaler = 3'b111;  // Maximum division
            write_data(test_data, test_prescaler);
            if (buffempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_02] Test6 slow: After write, buffempty should be 0, got %b", buffempty);
            end
            // Count cycles until charreceived toggles
            prev_charrec = charreceived;
            count_slow = 0;
            while (charreceived === prev_charrec && count_slow < 100000) begin
                @(posedge clk);
                count_slow++;
            end
            if (count_slow >= 100000) begin
                $fatal(1, "FAIL: [REQ_02] Test6 slow: Timeout waiting for charreceived");
            end
            // Wait for buffer to empty
            wait_charreceived_toggle();
            @(negedge clk);
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_02] Test6 slow: After transmission, buffempty should be 1, got %b", buffempty);
            end

            // Slow prescaler should take more cycles than fast prescaler
            if (count_slow <= count_fast) begin
                $fatal(1, "FAIL: [REQ_02] Test6: Slow prescaler (%0d cycles) should take more cycles than fast prescaler (%0d cycles)", count_slow, count_fast);
            end
        end

        $display("Test 6 PASSED");

        // All tests passed
        $display("PASS: [REQ_02]");
        $finish;
    end

endmodule
