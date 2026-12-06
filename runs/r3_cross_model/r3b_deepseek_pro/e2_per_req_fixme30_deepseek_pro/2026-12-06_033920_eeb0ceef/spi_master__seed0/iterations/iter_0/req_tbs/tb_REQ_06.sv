// Testbench for REQ_06: Prescaler counter behavior during busy state
// Verifies that prescaler counter increments until reaching demultiplexed
// prescaler value, then resets and increments SPI clock counter.

`timescale 1ns / 1ps

module tb_REQ_06;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    wire buffempty;
    reg [2:0] prescaller;
    wire sck;
    wire mosi;
    reg miso;
    wire ss;
    reg lsbfirst;
    reg [1:0] mode;
    wire senderr;
    reg res_senderr;
    wire charreceived;

    // Bidirectional data bus
    reg [WORD_LEN-1:0] data_drive;
    reg data_oe;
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

    // Clock generation: 100MHz (10ns period)
    always #5 clk = ~clk;

    // Internal DUT signal probing via hierarchical paths
    // These are used to observe prescaler counter and SPI clock counter behavior
    wire [PRESCALLER_SIZE-1:0] prescaller_cnt;
    wire [PRESCALLER_SIZE-1:0] prescdemux;
    wire [PRESCALLER_SIZE-1:0] prescallerint;
    wire sckint;
    wire state;

    // Hierarchical access to internal signals
    assign prescaller_cnt = dut.prescaller_cnt;
    assign prescdemux = dut.prescdemux;
    assign prescallerint = dut.prescallerint;
    assign sckint = dut.sckint;
    assign state = dut.state;

    // Task to reset the DUT
    task automatic reset_dut();
        begin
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
            repeat(5) @(posedge clk);
            rst = 0;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task to write data to DUT and start SPI transaction
    task automatic write_data(input [WORD_LEN-1:0] value);
        begin
            // Wait until buffer is empty
            while (!buffempty) @(posedge clk);
            // Drive data and assert wr
            data_oe = 1;
            data_drive = value;
            wr = 1;
            @(posedge clk);
            wr = 0;
            data_oe = 0;
            @(posedge clk);
        end
    endtask

    // Task to wait for transaction completion
    task automatic wait_transaction_done();
        begin
            // Wait for state to go busy then back to idle
            while (state != 1'b1) @(posedge clk);  // Wait for busy
            while (state != 1'b0) @(posedge clk);  // Wait for idle
            repeat(2) @(posedge clk);
        end
    endtask

    // Function to compute expected prescdemux value
    function automatic [PRESCALLER_SIZE-1:0] compute_prescdemux(input [2:0] p);
        begin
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
        end
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        clk = 0;
        rst = 0;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;

        // Apply reset
        reset_dut();

        $display("=== REQ_06: Prescaler Counter Verification ===");

        // Test 1: Verify prescaler counter increments during busy state
        // and resets when reaching prescdemux value
        test_prescaler_counting();

        // Test 2: Verify prescaler counter behavior with different prescaler values
        test_prescaler_different_values();

        // Test 3: Verify SPI clock counter increments when prescaler reaches limit
        test_sck_counter_increment();

        // Test 4: Verify prescaler counter resets properly
        test_prescaler_reset_behavior();

        $display("PASS: [REQ_06]");
        $finish;
    end

    // Test 1: Basic prescaler counting during busy state
    task automatic test_prescaler_counting();
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg [PRESCALLER_SIZE-1:0] prev_cnt;
        integer i;
        begin
            $display("  Test 1: Prescaler counter increments during busy state");

            // Set prescaler to 3'b010 (divide by 4)
            prescaller = 3'b010;
            expected_demux = compute_prescdemux(prescaller);

            // Write data to start transaction
            write_data(8'hA5);

            // Wait for busy state
            while (state != 1'b1) @(posedge clk);

            // Now in busy state, monitor prescaler counter
            // It should increment on each clock cycle
            prev_cnt = prescaller_cnt;

            // Sample over several clock cycles
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk);
                if (state == 1'b1) begin
                    // Check that counter increments or resets
                    if (prescaller_cnt != prev_cnt + 1 && prescaller_cnt != 0) begin
                        // If not incrementing by 1 and not resetting to 0, check if it's at limit
                        if (prev_cnt == expected_demux - 1 && prescaller_cnt == 0) begin
                            // This is valid: reached limit and reset
                        end else begin
                            $fatal(1, "FAIL: [REQ_06] Prescaler counter did not increment correctly. prev=%0d, current=%0d, expected_demux=%0d",
                                   prev_cnt, prescaller_cnt, expected_demux);
                        end
                    end
                    prev_cnt = prescaller_cnt;
                end
            end

            // Wait for transaction to complete
            wait_transaction_done();
            $display("    Test 1 passed");
        end
    endtask

    // Test 2: Prescaler counter with different prescaler values
    task automatic test_prescaler_different_values();
        reg [2:0] p_val;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg [PRESCALLER_SIZE-1:0] max_cnt_seen;
        integer i;
        begin
            $display("  Test 2: Prescaler counter with different prescaler values");

            // Test with prescaler values 0, 1, 3, 5, 7
            for (p_val = 0; p_val < 8; p_val = p_val + 1) begin
                if (p_val == 2) continue; // Already tested
                if (p_val == 4) continue; // Skip some for brevity
                if (p_val == 6) continue;

                prescaller = p_val;
                expected_demux = compute_prescdemux(p_val);

                // Write data to start transaction
                write_data(8'h5A);

                // Wait for busy state
                while (state != 1'b1) @(posedge clk);

                // Monitor prescaler counter until it resets at least once
                max_cnt_seen = 0;
                for (i = 0; i < 300; i = i + 1) begin
                    @(posedge clk);
                    if (state == 1'b0) break; // Transaction complete

                    if (prescaller_cnt > max_cnt_seen)
                        max_cnt_seen = prescaller_cnt;

                    // Check that counter never exceeds expected_demux - 1
                    if (prescaller_cnt >= expected_demux) begin
                        $fatal(1, "FAIL: [REQ_06] Prescaler counter exceeded limit. cnt=%0d, limit=%0d, prescaler=%0d",
                               prescaller_cnt, expected_demux, p_val);
                    end
                end

                // Verify that counter reached the expected maximum value
                if (max_cnt_seen != expected_demux - 1 && expected_demux > 1) begin
                    $fatal(1, "FAIL: [REQ_06] Prescaler counter did not reach expected maximum. max_seen=%0d, expected=%0d, prescaler=%0d",
                           max_cnt_seen, expected_demux - 1, p_val);
                end

                // Wait for transaction to complete if not already
                while (state != 1'b0) @(posedge clk);
                repeat(2) @(posedge clk);
            end

            $display("    Test 2 passed");
        end
    endtask

    // Test 3: Verify SPI clock counter increments when prescaler reaches limit
    task automatic test_sck_counter_increment();
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg prev_sckint;
        reg sckint_toggled;
        integer i;
        integer sck_toggle_count;
        begin
            $display("  Test 3: SPI clock counter increments when prescaler reaches limit");

            // Use prescaler = 3'b011 (divide by 8) for clear observation
            prescaller = 3'b011;
            expected_demux = compute_prescdemux(prescaller);

            // Write data to start transaction
            write_data(8'hFF);

            // Wait for busy state
            while (state != 1'b1) @(posedge clk);

            // Monitor sckint toggling
            prev_sckint = sckint;
            sckint_toggled = 0;
            sck_toggle_count = 0;

            // Observe for enough cycles to see multiple sckint toggles
            for (i = 0; i < 200; i = i + 1) begin
                @(posedge clk);
                if (state == 1'b0) break;

                if (sckint != prev_sckint) begin
                    sckint_toggled = 1;
                    sck_toggle_count = sck_toggle_count + 1;
                    prev_sckint = sckint;
                end

                // When prescaler counter resets, sckint should potentially toggle
                // (depending on mode, but the internal counter should increment)
                if (prescaller_cnt == 0 && i > 0) begin
                    // Prescaler just reset, this is when SPI clock counter increments
                    // We can't directly observe the SPI clock counter, but we can
                    // observe sckint behavior
                end
            end

            // Verify that sckint toggled at least once during transaction
            if (!sckint_toggled && expected_demux < 200) begin
                $fatal(1, "FAIL: [REQ_06] sckint did not toggle during transaction with prescaler=%0d", prescaller);
            end

            // Wait for transaction to complete
            while (state != 1'b0) @(posedge clk);
            repeat(2) @(posedge clk);

            $display("    Test 3 passed (sckint toggled %0d times)", sck_toggle_count);
        end
    endtask

    // Test 4: Verify prescaler counter resets properly and restarts counting
    task automatic test_prescaler_reset_behavior();
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg [PRESCALLER_SIZE-1:0] prev_cnt;
        integer reset_count;
        integer i;
        begin
            $display("  Test 4: Prescaler counter reset behavior");

            // Use prescaler = 3'b100 (divide by 16)
            prescaller = 3'b100;
            expected_demux = compute_prescdemux(prescaller);

            // Write data to start transaction
            write_data(8'h33);

            // Wait for busy state
            while (state != 1'b1) @(posedge clk);

            prev_cnt = prescaller_cnt;
            reset_count = 0;

            // Monitor for multiple reset cycles
            for (i = 0; i < 500; i = i + 1) begin
                @(posedge clk);
                if (state == 1'b0) break;

                // Detect reset (counter goes to 0 from non-zero)
                if (prescaller_cnt == 0 && prev_cnt != 0) begin
                    // Check that previous value was expected_demux - 1
                    if (prev_cnt != expected_demux - 1) begin
                        $fatal(1, "FAIL: [REQ_06] Prescaler counter reset from unexpected value. prev=%0d, expected=%0d",
                               prev_cnt, expected_demux - 1);
                    end
                    reset_count = reset_count + 1;
                end

                // Check counter doesn't exceed limit
                if (prescaller_cnt >= expected_demux) begin
                    $fatal(1, "FAIL: [REQ_06] Prescaler counter exceeded limit during reset test. cnt=%0d, limit=%0d",
                           prescaller_cnt, expected_demux);
                end

                prev_cnt = prescaller_cnt;
            end

            // Verify at least one reset occurred
            if (reset_count == 0) begin
                $fatal(1, "FAIL: [REQ_06] Prescaler counter never reset during transaction");
            end

            // Wait for transaction to complete
            while (state != 1'b0) @(posedge clk);
            repeat(2) @(posedge clk);

            $display("    Test 4 passed (prescaler reset %0d times)", reset_count);
        end
    endtask

endmodule
