`timescale 1ns / 1ps

module tb_REQ_FRAME_COUNTER;
    // DUT signals
    reg        reset;
    reg        mdc;
    wire       mdio;
    reg  [4:0] dev_addr;
    wire [4:0] reg_addr;
    wire       reg_read;
    wire       reg_write;
    wire [15:0] reg_dout;
    reg  [15:0] reg_din;

    // Testbench control signals for mdio bidirectional
    reg        mdio_drive;
    reg        mdio_out;
    wire       mdio_in;
    assign mdio = mdio_drive ? mdio_out : 1'bz;
    assign mdio_in = mdio;

    // DUT instantiation
    mdio_slave dut (
        .reset    (reset),
        .mdc      (mdc),
        .mdio     (mdio),
        .dev_addr (dev_addr),
        .reg_addr (reg_addr),
        .reg_read (reg_read),
        .reg_write(reg_write),
        .reg_dout (reg_dout),
        .reg_din  (reg_din)
    );

    // Internal DUT signals for verification (via hierarchical access)
    // These are used to observe the internal counter and flags.
    wire [4:0] cnt_32 = dut.cnt_32;
    wire       ok_5   = dut.ok_5;
    wire       ok_10  = dut.ok_10;
    wire       ok_16  = dut.ok_16;
    wire       ok_32  = dut.ok_32;
    wire       mdio_wait = dut.mdio_wait;
    wire       en_phy_add = dut.en_phy_add;
    wire       en_reg_add = dut.en_reg_add;
    wire       en_data_out = dut.en_data_out;
    wire       en_data_in  = dut.en_data_in;
    wire       shift_data_in = dut.shift_data_in;
    wire       cd_oe = dut.cd_oe;

    // Clock generation: 100MHz MDC clock (10ns period)
    always #5 mdc = ~mdc;

    // Task to drive a complete MDIO frame
    // op: 2'b10 = read, 2'b01 = write
    // phy_addr: 5-bit physical address
    // reg_addr_val: 5-bit register address
    // write_data: 16-bit data for write operations
    // read_data: expected 16-bit data for read operations (from reg_din)
    task automatic mdio_frame(
        input [1:0]  op,
        input [4:0]  phy_addr,
        input [4:0]  reg_addr_val,
        input [15:0] write_data,
        input [15:0] read_data
    );
        integer i;
        reg [31:0] frame;
        reg [15:0] captured_read;
        begin
            // Build the 32-bit frame
            // Preamble: 32 ones (but we start from the first bit of the frame)
            // Actually MDIO frame: 32 bits of preamble (all 1s), then start (01),
            // then op (2 bits), phy_addr (5 bits), reg_addr (5 bits), turn-around (2 bits), data (16 bits)
            // But the DUT expects the preamble to be shifted in. We'll send the full 64-bit sequence:
            // 32 ones, then 01, then op, phy_addr, reg_addr, TA, data.
            // However, the DUT's counter cnt_32 tracks the 32-bit frame AFTER the preamble.
            // The specification says: "The module continuously shifts in bits from the mdio line to form
            // the PHY address and register address during the preamble and frame start sequence."
            // The counter cnt_32 is used to track progress through the 32-bit MDIO frame.
            // Let's send the full sequence: 32 ones (preamble), then start (01), then op (2), phy_addr (5),
            // reg_addr (5), turn-around (2), data (16). Total 64 bits.
            // The DUT's mdio_wait state waits for the start of frame. We'll drive the preamble.

            // Preamble: 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                mdio_drive = 1;
                mdio_out = 1;
            end

            // Start of frame: 01
            @(negedge mdc);
            mdio_out = 0;
            @(negedge mdc);
            mdio_out = 1;

            // Op code (2 bits)
            @(negedge mdc);
            mdio_out = op[1];
            @(negedge mdc);
            mdio_out = op[0];

            // PHY address (5 bits, MSB first)
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                mdio_out = phy_addr[i];
            end

            // Register address (5 bits, MSB first)
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                mdio_out = reg_addr_val[i];
            end

            // Turn-around (2 bits)
            if (op == 2'b10) begin // Read
                // TA: master drives 1, then slave drives 0 (but we need to release bus)
                @(negedge mdc);
                mdio_out = 1; // Master drives 1
                @(negedge mdc);
                mdio_drive = 0; // Release bus for slave to drive 0
                // Wait for slave to drive
                @(negedge mdc);
                // Now slave will drive data, we capture
                captured_read = 0;
                for (i = 15; i >= 0; i = i - 1) begin
                    @(negedge mdc);
                    captured_read[i] = mdio_in;
                end
                // Check read data
                if (captured_read !== read_data) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read data mismatch. Expected: 0x%04h, Got: 0x%04h", read_data, captured_read);
                end
                // After data, master drives bus high for next preamble? Not needed.
                mdio_drive = 1;
                mdio_out = 1;
            end else begin // Write
                // TA: master drives 1, then 0
                @(negedge mdc);
                mdio_out = 1;
                @(negedge mdc);
                mdio_out = 0;
                // Data (16 bits, MSB first)
                for (i = 15; i >= 0; i = i - 1) begin
                    @(negedge mdc);
                    mdio_out = write_data[i];
                end
            end

            // End of frame: drive high for at least one cycle
            @(negedge mdc);
            mdio_out = 1;
            @(negedge mdc);
        end
    endtask

    // Task to apply reset
    task automatic apply_reset();
        begin
            reset = 1;
            mdio_drive = 1;
            mdio_out = 1;
            @(posedge mdc);
            @(posedge mdc);
            reset = 0;
            @(posedge mdc);
        end
    endtask

    // Task to check counter value and flags
    task automatic check_counter(
        input [4:0] expected_cnt,
        input       expected_ok_5,
        input       expected_ok_10,
        input       expected_ok_16,
        input       expected_ok_32,
        input string context
    );
        begin
            @(negedge mdc); // Sample after negedge to allow settling
            if (cnt_32 !== expected_cnt) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %s: cnt_32 mismatch. Expected: %0d, Got: %0d", context, expected_cnt, cnt_32);
            end
            if (ok_5 !== expected_ok_5) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %s: ok_5 mismatch. Expected: %0b, Got: %0b", context, expected_ok_5, ok_5);
            end
            if (ok_10 !== expected_ok_10) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %s: ok_10 mismatch. Expected: %0b, Got: %0b", context, expected_ok_10, ok_10);
            end
            if (ok_16 !== expected_ok_16) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %s: ok_16 mismatch. Expected: %0b, Got: %0b", context, expected_ok_16, ok_16);
            end
            if (ok_32 !== expected_ok_32) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %s: ok_32 mismatch. Expected: %0b, Got: %0b", context, expected_ok_32, ok_32);
            end
        end
    endtask

    // Task to send a partial frame and then cause an error (address mismatch) to test counter reset
    task automatic send_partial_frame_with_mismatch(
        input [4:0] wrong_phy_addr,
        input [4:0] reg_addr_val,
        input [1:0] op
    );
        integer i;
        begin
            // Preamble: 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                mdio_drive = 1;
                mdio_out = 1;
            end
            // Start: 01
            @(negedge mdc);
            mdio_out = 0;
            @(negedge mdc);
            mdio_out = 1;
            // Op
            @(negedge mdc);
            mdio_out = op[1];
            @(negedge mdc);
            mdio_out = op[0];
            // PHY address (wrong)
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                mdio_out = wrong_phy_addr[i];
            end
            // After PHY address, the DUT will check phy_add_ok. If mismatch, it should go to idle and reset counter.
            // We'll stop driving after a few more bits to ensure it resets.
            // Send a few more bits (register address) but they should be ignored.
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                mdio_out = reg_addr_val[i];
            end
            // End
            @(negedge mdc);
            mdio_out = 1;
            @(negedge mdc);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mdc = 0;
        reset = 0;
        dev_addr = 5'b10101; // Device address 21
        reg_din = 16'hABCD;  // Data to be read
        mdio_drive = 1;
        mdio_out = 1;

        // Apply reset
        apply_reset();

        // After reset, counter should be 0, all flags 0
        check_counter(0, 0, 0, 0, 0, "After reset");

        // Test scenario: counter_enabled
        // Send a write frame and observe counter increments
        $display("Test: counter_enabled");
        fork
            begin
                mdio_frame(2'b01, dev_addr, 5'b00010, 16'h1234, 16'h0000);
            end
            begin
                // Monitor counter during the frame
                // After preamble and start, the counter starts counting.
                // We need to check at specific points.
                // The counter increments on each mdc cycle during the frame.
                // Let's check after each phase.
                // Wait for preamble to finish (32 cycles) and start (2 cycles)
                repeat(34) @(negedge mdc);
                // Now we are at the beginning of the frame (op phase)
                // Counter should be 0 initially? Actually, the counter starts from 0 and increments.
                // The DUT's mdio_run state machine controls when cnt_32 increments.
                // Let's observe the counter at key points.
                // We'll check after each phase using the flags.
                // Wait for ok_5 (after PHY address)
                @(posedge ok_5);
                check_counter(5, 1, 0, 0, 0, "After PHY address (ok_5)");
                // Wait for ok_10 (after REG address)
                @(posedge ok_10);
                check_counter(10, 1, 1, 0, 0, "After REG address (ok_10)");
                // Wait for ok_16 (after turn-around)
                @(posedge ok_16);
                check_counter(16, 1, 1, 1, 0, "After turn-around (ok_16)");
                // Wait for ok_32 (end of frame)
                @(posedge ok_32);
                check_counter(0, 0, 0, 0, 0, "After frame end (ok_32) - counter should reset");
            end
        join

        // Test scenario: counter_disabled
        // When mdio_wait is high, counter should not increment
        $display("Test: counter_disabled");
        // After a frame, the DUT goes to mdio_wait state. Counter should be 0.
        check_counter(0, 0, 0, 0, 0, "In mdio_wait state");
        // Drive some random data without a valid start sequence, counter should stay 0
        repeat(10) begin
            @(negedge mdc);
            mdio_out = $random;
        end
        check_counter(0, 0, 0, 0, 0, "Random data without start - counter should remain 0");

        // Test scenario: preamble_terminal_count
        // The counter should not count during preamble. It starts after start of frame.
        // We already verified that after preamble, counter is 0.
        $display("Test: preamble_terminal_count");
        // Send a frame and check counter just after start of frame (before op)
        fork
            begin
                // Send a read frame
                mdio_frame(2'b10, dev_addr, 5'b00011, 16'h0000, reg_din);
            end
            begin
                // Wait for preamble to finish
                repeat(32) @(negedge mdc);
                // Now we are at the start bit (0)
                @(negedge mdc); // start bit 0
                @(negedge mdc); // start bit 1
                // Counter should still be 0 (or just starting)
                if (cnt_32 > 1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] preamble_terminal_count: Counter should be 0 or 1 after start, got %0d", cnt_32);
                end
                // Wait for ok_5
                @(posedge ok_5);
                check_counter(5, 1, 0, 0, 0, "preamble_terminal_count: after ok_5");
                @(posedge ok_32);
            end
        join

        // Test scenario: read_phy_terminal_count
        $display("Test: read_phy_terminal_count");
        fork
            begin
                mdio_frame(2'b10, dev_addr, 5'b00100, 16'h0000, reg_din);
            end
            begin
                @(posedge ok_5);
                check_counter(5, 1, 0, 0, 0, "read_phy_terminal_count: ok_5");
                @(posedge ok_32);
            end
        join

        // Test scenario: write_phy_terminal_count
        $display("Test: write_phy_terminal_count");
        fork
            begin
                mdio_frame(2'b01, dev_addr, 5'b00101, 16'h5678, 16'h0000);
            end
            begin
                @(posedge ok_5);
                check_counter(5, 1, 0, 0, 0, "write_phy_terminal_count: ok_5");
                @(posedge ok_32);
            end
        join

        // Test scenario: read_register_terminal_count
        $display("Test: read_register_terminal_count");
        fork
            begin
                mdio_frame(2'b10, dev_addr, 5'b00110, 16'h0000, reg_din);
            end
            begin
                @(posedge ok_10);
                check_counter(10, 1, 1, 0, 0, "read_register_terminal_count: ok_10");
                @(posedge ok_32);
            end
        join

        // Test scenario: write_register_terminal_count
        $display("Test: write_register_terminal_count");
        fork
            begin
                mdio_frame(2'b01, dev_addr, 5'b00111, 16'h9ABC, 16'h0000);
            end
            begin
                @(posedge ok_10);
                check_counter(10, 1, 1, 0, 0, "write_register_terminal_count: ok_10");
                @(posedge ok_32);
            end
        join

        // Test scenario: read_data_terminal_count
        $display("Test: read_data_terminal_count");
        fork
            begin
                mdio_frame(2'b10, dev_addr, 5'b01000, 16'h0000, reg_din);
            end
            begin
                @(posedge ok_16);
                check_counter(16, 1, 1, 1, 0, "read_data_terminal_count: ok_16");
                @(posedge ok_32);
                check_counter(0, 0, 0, 0, 0, "read_data_terminal_count: after ok_32");
            end
        join

        // Test scenario: write_data_terminal_count
        $display("Test: write_data_terminal_count");
        fork
            begin
                mdio_frame(2'b01, dev_addr, 5'b01001, 16'hDEF0, 16'h0000);
            end
            begin
                @(posedge ok_16);
                check_counter(16, 1, 1, 1, 0, "write_data_terminal_count: ok_16");
                @(posedge ok_32);
                check_counter(0, 0, 0, 0, 0, "write_data_terminal_count: after ok_32");
            end
        join

        // Test counter reset on address mismatch (error condition)
        $display("Test: counter reset on address mismatch");
        // Send a frame with wrong PHY address
        fork
            begin
                send_partial_frame_with_mismatch(5'b00000, 5'b00000, 2'b10);
            end
            begin
                // Wait for the PHY address phase to complete (ok_5 should NOT assert because phy_add_ok will be 0)
                // Instead, the DUT should go back to idle and reset counter.
                // We need to check that counter resets to 0 after the mismatch.
                // The DUT checks phy_add_ok after shifting in the PHY address.
                // Let's wait for a few cycles after the PHY address bits are sent.
                repeat(40) @(negedge mdc); // Wait enough time
                // Counter should be 0
                if (cnt_32 !== 0) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter should be 0 after address mismatch, got %0d", cnt_32);
                end
                // Also check that we are in mdio_wait state
                if (mdio_wait !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] DUT should be in mdio_wait after address mismatch");
                end
            end
        join

        // Test counter reset on reset signal
        $display("Test: counter reset on reset assertion");
        // Start a frame
        fork
            begin
                // Send a write frame but apply reset in the middle
                // Preamble
                repeat(32) @(negedge mdc);
                mdio_out = 0; // start
                @(negedge mdc);
                mdio_out = 1;
                @(negedge mdc);
                // Op
                mdio_out = 1;
                @(negedge mdc);
                mdio_out = 0;
                @(negedge mdc);
                // PHY address (matching)
                for (int i = 4; i >= 0; i = i - 1) begin
                    @(negedge mdc);
                    mdio_out = dev_addr[i];
                end
                // Now counter should be 5
                @(negedge mdc);
                // Apply reset
                reset = 1;
                @(posedge mdc);
                @(posedge mdc);
                reset = 0;
                // Check counter
                if (cnt_32 !== 0) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter should be 0 after reset during frame, got %0d", cnt_32);
                end
                // End the frame prematurely
                mdio_out = 1;
                @(negedge mdc);
            end
            begin
                // Wait for the reset check
                @(negedge reset);
                @(posedge mdc);
                if (cnt_32 !== 0) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter should be 0 immediately after reset, got %0d", cnt_32);
                end
            end
        join

        // Additional check: counter increments correctly for multiple frames
        $display("Test: multiple frames counter consistency");
        repeat(3) begin
            fork
                begin
                    mdio_frame(2'b01, dev_addr, 5'b00001, 16'h1111, 16'h0000);
                end
                begin
                    @(posedge ok_5);
                    check_counter(5, 1, 0, 0, 0, "Multi-frame: ok_5");
                    @(posedge ok_10);
                    check_counter(10, 1, 1, 0, 0, "Multi-frame: ok_10");
                    @(posedge ok_16);
                    check_counter(16, 1, 1, 1, 0, "Multi-frame: ok_16");
                    @(posedge ok_32);
                    check_counter(0, 0, 0, 0, 0, "Multi-frame: ok_32");
                end
            join
        end

        $display("PASS: [REQ_FRAME_COUNTER]");
        $finish;
    end

endmodule
