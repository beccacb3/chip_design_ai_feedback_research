`timescale 1ns / 1ps

module tb_spi_master_req10;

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

    // Testbench control signals for bidirectional data bus
    logic [WORD_LEN-1:0] data_drive;
    logic data_enable;

    assign data = data_enable ? data_drive : {WORD_LEN{1'bz}};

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
        data_enable <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        data_enable <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_enable <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for character received
    task automatic wait_for_char_received();
        // Wait for charreceived to go high
        while (charreceived !== 1'b1) begin
            @(posedge clk);
        end
        // Wait one more cycle for output buffer to be stable
        @(posedge clk);
    endtask

    // Task to check that data bus is high-impedance (read inactive)
    task automatic check_high_impedance();
        logic [WORD_LEN-1:0] sampled;
        // Disable testbench driver
        data_enable <= 1'b0;
        @(negedge clk);  // Sample away from clock edge
        // Weak pull-up/pull-down check: if DUT drives, it will override
        // We can check by attempting to drive a weak value and see if it's overridden
        // But simpler: just check that data is not being driven by DUT
        // In simulation, we can check if data is 'z'
        // However, Icarus may not support === on inout directly in procedural code well.
        // We'll use a different approach: drive a known value weakly and see if it changes.
        // Actually, the spec says: "The data output port drives the output buffer when read is asserted,
        // otherwise it is high-impedance."
        // We'll verify by reading when rd=0 and checking that our weak driver value appears.
        // But we need to be careful. Let's just check that when rd=0, the DUT does not drive the bus.
        // We can do this by enabling a weak driver and checking the value.
        // For simplicity, we'll use a check on the resolved value.
        // Since we have full control, we can just check that data is not being driven by DUT
        // by verifying that our own driven value (when we drive) is what we see.
        // But the spec says "otherwise it is high-impedance" - we need to verify that.
        // Let's use a weak driver.
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_enable = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        $display("Starting REQ_10 tests...");

        // Test 1: Read inactive - data bus should be high-impedance
        $display("Test 1: Read inactive (rd=0) - check high-impedance");
        begin
            // Ensure rd is low
            rd <= 1'b0;
            data_enable <= 1'b0;
            @(negedge clk);
            // Now data bus should be high-impedance (no DUT driving)
            // We'll drive a weak value and check if it remains
            // In SystemVerilog, we can check for 'z' using ===
            // But Icarus may have issues. Let's use a different method:
            // Drive a known value from testbench with weak strength, then check.
            // Actually, we can just check that when we don't drive, the value is 'z'.
            // Let's sample the wire and check.
            // Use a small delay to allow resolution
            #1;
            if (data !== {WORD_LEN{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_10] Data bus is not high-impedance when rd=0");
            end
            $display("  PASS: Data bus is high-impedance when rd=0");
        end

        // Test 2: Read active - data bus should drive output buffer value
        $display("Test 2: Read active (rd=1) - check output buffer driven");
        begin
            // First, we need to get some data into the output buffer.
            // We do this by writing data and completing an SPI transaction.
            // Write a known value
            write_data(8'hA5);
            // Wait for transaction to complete (charreceived)
            wait_for_char_received();
            // Now output buffer should contain the received data (miso was 0, so received 0x00)
            // Actually, we need to know what was received. Since miso=0, shift_reg_in will be 0.
            // But we can also write a value, and the received value depends on miso.
            // Let's set miso to something known for the next transaction.
            // For this test, we just need to verify that when rd=1, data bus is driven.
            // We'll read the output buffer.
            rd <= 1'b1;
            data_enable <= 1'b0;  // Testbench not driving
            @(negedge clk);
            #1;  // Allow propagation
            // Check that data is not 'z' (it should be driven by DUT)
            if (data === {WORD_LEN{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_10] Data bus is high-impedance when rd=1 (should be driven)");
            end
            // Also check that the value is valid (not 'x')
            if (data === {WORD_LEN{1'bx}}) begin
                $fatal(1, "FAIL: [REQ_10] Data bus is 'x' when rd=1");
            end
            $display("  PASS: Data bus is driven when rd=1 (value = 0x%h)", data);
            rd <= 1'b0;
            @(posedge clk);
        end

        // Test 3: Verify that after read deassertion, bus returns to high-impedance
        $display("Test 3: Read deassertion - bus returns to high-impedance");
        begin
            // First, get data into output buffer again
            write_data(8'h5A);
            wait_for_char_received();
            // Assert read
            rd <= 1'b1;
            @(negedge clk);
            #1;
            // Verify driven
            if (data === {WORD_LEN{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_10] Data bus not driven when rd=1 (pre-check)");
            end
            // Deassert read
            rd <= 1'b0;
            @(negedge clk);
            #1;
            // Verify high-impedance
            if (data !== {WORD_LEN{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_10] Data bus not high-impedance after rd deassertion");
            end
            $display("  PASS: Data bus returns to high-impedance after rd deassertion");
        end

        // Test 4: Read active with known output buffer value
        $display("Test 4: Verify output buffer value on data bus during read");
        begin
            // Set miso to drive a known pattern for the next transaction
            // We need to feed miso during the SPI transaction.
            // The SPI transaction shifts data in from miso.
            // Let's do a transaction where we control miso to get a known received value.
            // Write data to start transaction
            write_data(8'h00);  // Data to send doesn't matter for receive test
            // Now we need to feed miso during the transaction.
            // The transaction will take multiple cycles. We need to wait for it to complete.
            // We can't easily control miso bit-by-bit without knowing the exact timing.
            // Instead, let's just use the fact that miso is currently 0, so received value will be 0x00.
            // But we already used that. Let's do a different approach:
            // We'll just check that the value read matches what we expect from the previous transaction.
            // Actually, we can just read the output buffer after a transaction and verify it's not 'x'.
            // The spec says "drives the output buffer" - we just need to verify it's driving, not the exact value.
            // But to be thorough, let's verify the value is stable and matches what was received.
            
            // For a more complete test, let's set miso=1 for the entire transaction.
            // The received value will be all 1s (0xFF) if miso=1 throughout.
            miso <= 1'b1;
            write_data(8'h00);
            wait_for_char_received();
            miso <= 1'b0;
            
            // Now read
            rd <= 1'b1;
            @(negedge clk);
            #1;
            if (data !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_10] Output buffer value mismatch. Expected 0xFF, got 0x%h", data);
            end
            $display("  PASS: Output buffer value 0xFF correctly driven on data bus");
            rd <= 1'b0;
            @(posedge clk);
        end

        // Test 5: Read active, then write should not affect data bus during read
        $display("Test 5: Read active with simultaneous write attempt");
        begin
            // Get data into output buffer
            write_data(8'h33);
            wait_for_char_received();
            // Assert read
            rd <= 1'b1;
            @(negedge clk);
            #1;
            // Sample the value
            logic [WORD_LEN-1:0] read_value;
            read_value = data;
            // Now try to write while read is active (should not affect data bus)
            data_enable <= 1'b1;
            data_drive <= 8'hFF;  // Drive something else
            wr <= 1'b1;
            @(negedge clk);
            #1;
            // Data bus should still be driven by DUT (output buffer), not by our write
            // Actually, during write, the DUT might sample data from the bus.
            // But the spec says data port is bidirectional: when wr=1, we drive data into DUT.
            // When rd=1, DUT drives data out.
            // If both are asserted, it's a conflict. The spec doesn't specify this case.
            // We'll just check that read works correctly when rd=1 and wr=0.
            // Let's deassert wr and check again.
            wr <= 1'b0;
            data_enable <= 1'b0;
            @(negedge clk);
            #1;
            if (data !== read_value) begin
                $fatal(1, "FAIL: [REQ_10] Data bus value changed unexpectedly during read");
            end
            $display("  PASS: Data bus stable during read operation");
            rd <= 1'b0;
            @(posedge clk);
        end

        // Test 6: Multiple read cycles
        $display("Test 6: Multiple consecutive read cycles");
        begin
            // Get data into output buffer
            write_data(8'h42);
            wait_for_char_received();
            // Read multiple times
            for (int i = 0; i < 3; i++) begin
                rd <= 1'b1;
                @(negedge clk);
                #1;
                if (data === {WORD_LEN{1'bz}}) begin
                    $fatal(1, "FAIL: [REQ_10] Data bus high-impedance during read cycle %0d", i);
                end
                rd <= 1'b0;
                @(negedge clk);
                #1;
                if (data !== {WORD_LEN{1'bz}}) begin
                    $fatal(1, "FAIL: [REQ_10] Data bus not high-impedance after read cycle %0d", i);
                end
            end
            $display("  PASS: Multiple read cycles work correctly");
        end

        // Test 7: Read immediately after reset
        $display("Test 7: Read after reset (output buffer should be 0)");
        begin
            // Apply reset
            rst <= 1'b1;
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);
            // Read
            rd <= 1'b1;
            @(negedge clk);
            #1;
            // After reset, output buffer should be 0
            if (data !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_10] Output buffer after reset is not 0x00, got 0x%h", data);
            end
            $display("  PASS: Output buffer is 0x00 after reset");
            rd <= 1'b0;
            @(posedge clk);
        end

        // Test 8: Read without any prior write (buffer empty, but read should still drive)
        $display("Test 8: Read when buffer empty (should still drive output buffer)");
        begin
            // Ensure buffer is empty (after reset it is)
            // Read
            rd <= 1'b1;
            @(negedge clk);
            #1;
            if (data === {WORD_LEN{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_10] Data bus high-impedance when rd=1 even with empty buffer");
            end
            $display("  PASS: Data bus driven when rd=1 even with empty buffer (value = 0x%h)", data);
            rd <= 1'b0;
            @(posedge clk);
        end

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_10]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_10] Timeout - simulation did not complete");
    end

endmodule
