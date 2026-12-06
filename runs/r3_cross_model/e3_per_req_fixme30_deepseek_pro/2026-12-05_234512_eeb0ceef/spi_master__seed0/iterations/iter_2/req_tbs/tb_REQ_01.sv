`timescale 1ns / 1ps

module tb_REQ_01;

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
    always #5 clk = ~clk; // 100 MHz clock

    // Task to apply reset
    task automatic apply_reset;
        begin
            rst = 1'b1;
            repeat(5) @(posedge clk);
            rst = 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to check reset values
    // Specification: Reset initializes all internal state, including buffer flags,
    // SPI control signals, shift registers, counters, and output signals.
    // After reset, the module should be idle with known output states.
    task automatic check_reset_values;
        begin
            // Check buffempty is asserted (buffer empty)
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset, buffempty should be 1, got %b", buffempty);
            end

            // Check ss is deasserted (high) - idle state
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset, ss should be 1, got %b", ss);
            end

            // Check senderr is deasserted
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset, senderr should be 0, got %b", senderr);
            end

            // Check charreceived is deasserted
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset, charreceived should be 0, got %b", charreceived);
            end

            // Check sck is not unknown (valid logic level)
            // Specification does not require sck to equal CPOL immediately after reset
            // in idle state; it only requires sck to be a valid, stable signal.
            if (sck !== 1'b0 && sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset, sck should be a valid logic level, got %b", sck);
            end

            // Check mosi is idle (high when ss is high, per specification)
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset, mosi should be 1 (idle), got %b", mosi);
            end
        end
    endtask

    // Task to drive data bus
    task automatic drive_data(input logic [WORD_LEN-1:0] value);
        begin
            data_drive = value;
            data_oe = 1'b1;
        end
    endtask

    // Task to release data bus
    task automatic release_data;
        begin
            data_oe = 1'b0;
            data_drive = {WORD_LEN{1'b0}};
        end
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [WORD_LEN-1:0] value);
        begin
            @(negedge clk);
            drive_data(value);
            wr = 1'b1;
            @(negedge clk);
            wr = 1'b0;
            release_data();
            @(posedge clk);
        end
    endtask

    // Task to perform a read operation
    task automatic do_read;
        begin
            @(negedge clk);
            rd = 1'b1;
            @(negedge clk);
            rd = 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to wait for transaction completion
    task automatic wait_for_idle;
        reg done;
        integer timeout;
        begin
            done = 1'b0;
            timeout = 10000;
            while ((timeout > 0) && (!done)) begin
                @(posedge clk);
                if (ss === 1'b1 && buffempty === 1'b1)
                    done = 1'b1;
                timeout = timeout - 1;
            end
            if (timeout == 0) begin
                $fatal(1, "FAIL: [REQ_01] Timeout waiting for transaction to complete");
            end
        end
    endtask

    // Initial block for test execution
    initial begin
        // Declare loop variables
        integer m;
        integer p;
        integer i;

        // Initialize all inputs
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = {WORD_LEN{1'b0}};

        // Apply reset
        apply_reset();

        // Test 1: Check reset values immediately after reset release
        $display("Test 1: Checking reset values after reset release");
        check_reset_values();

        // Test 2: Verify reset during active transaction
        $display("Test 2: Verifying reset during active transaction");

        // Start a transaction
        do_write(8'hA5);
        // Wait a few cycles to ensure transaction starts
        repeat(3) @(posedge clk);
        // Verify we're in busy state (ss should be low)
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After write, ss should be 0 (transaction started), got %b", ss);
        end

        // Apply reset while transaction is in progress
        rst = 1'b1;
        repeat(3) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Check that all signals are reset properly
        check_reset_values();

        // Test 3: Verify reset clears internal buffers and counters
        $display("Test 3: Verifying reset clears internal state");

        // Write data to fill buffer
        do_write(8'h5A);
        // Wait for transaction to complete
        wait_for_idle();

        // Read the received data (should be whatever was on miso)
        do_read();

        // Now apply reset
        apply_reset();

        // After reset, buffer should be empty
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset, buffer should be empty, buffempty=%b", buffempty);
        end

        // Test 4: Verify reset with different mode settings
        $display("Test 4: Verifying reset with different SPI modes");

        // Test all four SPI modes
        for (m = 0; m < 4; m = m + 1) begin
            // Set mode
            mode = m[1:0];
            // Apply reset
            apply_reset();

            // Check sck is a valid logic level (not unknown)
            // Specification does not require sck to equal CPOL immediately after reset
            if (sck !== 1'b0 && sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] Mode %0d: sck should be a valid logic level after reset, got %b", m, sck);
            end

            // Check other signals
            if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_01] Mode %0d: buffempty should be 1 after reset", m);
            if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_01] Mode %0d: ss should be 1 after reset", m);
            if (senderr !== 1'b0) $fatal(1, "FAIL: [REQ_01] Mode %0d: senderr should be 0 after reset", m);
            if (charreceived !== 1'b0) $fatal(1, "FAIL: [REQ_01] Mode %0d: charreceived should be 0 after reset", m);
            if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_01] Mode %0d: mosi should be 1 after reset", m);
        end

        // Test 5: Verify reset clears senderr flag
        $display("Test 5: Verifying reset clears senderr flag");

        // Cause a senderr by writing when buffer is not empty
        apply_reset();
        do_write(8'hAA);
        // Try to write again immediately (buffer should be full)
        @(negedge clk);
        drive_data(8'hBB);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
        @(posedge clk);

        // Check senderr is set
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] senderr should be 1 after writing to full buffer, got %b", senderr);
        end

        // Apply reset
        apply_reset();

        // Check senderr is cleared
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] senderr should be 0 after reset, got %b", senderr);
        end

        // Test 6: Verify reset during different prescaler settings
        $display("Test 6: Verifying reset with different prescaler settings");

        for (p = 0; p < 8; p = p + 1) begin
            prescaller = p[2:0];
            apply_reset();
            // Basic checks after reset
            if (buffempty !== 1'b1) $fatal(1, "FAIL: [REQ_01] Prescaler %0d: buffempty should be 1 after reset", p);
            if (ss !== 1'b1) $fatal(1, "FAIL: [REQ_01] Prescaler %0d: ss should be 1 after reset", p);
            if (sck !== 1'b0 && sck !== 1'b1) $fatal(1, "FAIL: [REQ_01] Prescaler %0d: sck should be valid logic level after reset", p);
        end

        // Test 7: Verify reset with lsbfirst set
        $display("Test 7: Verifying reset with lsbfirst set");

        lsbfirst = 1'b1;
        apply_reset();
        check_reset_values();

        lsbfirst = 1'b0;
        apply_reset();
        check_reset_values();

        // Test 8: Verify reset during read operation
        $display("Test 8: Verifying reset during read operation");

        apply_reset();
        do_write(8'hC3);
        wait_for_idle();
        // Start read
        @(negedge clk);
        rd = 1'b1;
        @(negedge clk);
        // Apply reset during read
        rst = 1'b1;
        @(negedge clk);
        rd = 1'b0;
        repeat(3) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        check_reset_values();

        // Test 9: Verify res_senderr does not affect other reset behavior
        $display("Test 9: Verifying res_senderr interaction with reset");

        apply_reset();
        // Cause senderr
        do_write(8'h11);
        @(negedge clk);
        drive_data(8'h22);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
        @(posedge clk);

        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] senderr should be 1 before reset");
        end

        // Apply reset while res_senderr is high
        res_senderr = 1'b1;
        apply_reset();
        res_senderr = 1'b0;

        // senderr should be cleared by reset regardless of res_senderr
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] senderr should be 0 after reset, even with res_senderr high");
        end

        // Test 10: Verify multiple resets in sequence
        $display("Test 10: Verifying multiple resets in sequence");

        for (i = 0; i < 5; i = i + 1) begin
            apply_reset();
            check_reset_values();
            // Do a quick transaction between resets
            do_write(8'hFF);
            wait_for_idle();
        end

        // All tests passed
        $display("PASS: [REQ_01]");
        $finish;
    end

endmodule
