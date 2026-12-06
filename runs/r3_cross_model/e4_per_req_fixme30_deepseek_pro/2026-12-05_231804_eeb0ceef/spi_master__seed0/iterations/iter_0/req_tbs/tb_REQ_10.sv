module tb_REQ_10;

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

    // Testbench control signals for bidirectional data bus
    logic [WORD_LEN-1:0] tb_data_out;
    logic tb_data_drive;

    // Bidirectional data bus control
    assign data = tb_data_drive ? tb_data_out : {WORD_LEN{1'bz}};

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

    // Task to perform a write operation to load data into the DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait for buffer to be empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert write
        tb_data_out = value;
        tb_data_drive = 1'b1;
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        tb_data_drive = 1'b0;
        // Wait for DUT to start transaction (state goes busy)
        // and then complete (charreceived toggles)
        // We need to wait until charreceived toggles to know data is received
        // But for REQ_10 we just need to check data bus behavior during rd
    endtask

    // Task to wait for a character to be received after a write
    task automatic wait_char_received();
        logic prev_charreceived;
        prev_charreceived = charreceived;
        // Wait for charreceived to toggle
        while (charreceived === prev_charreceived) begin
            @(posedge clk);
        end
    endtask

    // Task to perform a read operation and check data bus value
    task automatic check_read_data(input [WORD_LEN-1:0] expected);
        logic [WORD_LEN-1:0] read_val;
        // Assert rd
        rd = 1'b1;
        // Small delay for combinational logic to settle
        #1;
        // Sample data bus
        read_val = data;
        // Check if data matches expected
        if (read_val !== expected) begin
            $fatal(1, "FAIL: [REQ_10] Read data mismatch. Expected: %h, Got: %h", expected, read_val);
        end
        @(posedge clk);
        rd = 1'b0;
    endtask

    // Task to check that data bus is high-impedance when rd is inactive
    task automatic check_high_impedance();
        logic [WORD_LEN-1:0] read_val;
        // Ensure rd is low
        rd = 1'b0;
        // Ensure tb is not driving
        tb_data_drive = 1'b0;
        // Small delay
        #1;
        // Try to read data bus - it should be high-z
        // In simulation, we can check if the bus is floating by attempting to pull it
        // But a simpler check: if we drive a weak value and see if it holds?
        // Actually, we can just check that the DUT is not driving by verifying
        // that the data bus is 'z'. However, in Verilog, reading a 'z' gives 'x'.
        // We'll use a weak pull-down to detect high-impedance.
        // But the spec says: "The data output port drives the output buffer when read is asserted,
        // otherwise it is high-impedance."
        // We can verify by releasing our drive and checking that the bus is not being driven
        // by the DUT. We'll use a weak pull-up/pull-down check.
        // For simplicity, we'll just check that when rd=0, the DUT doesn't drive the bus
        // by verifying that if we drive a known value weakly, it remains.
        // However, Icarus Verilog may not support weak drivers well.
        // Alternative: We can check that the DUT's internal output buffer is not driving
        // by observing that the data bus is 'z' when we release.
        // But reading 'z' gives 'x' in some simulators.
        // Let's use a different approach: We'll drive a known value, release, and see if it holds.
        // Actually, the simplest check: When rd=0, the DUT should not drive data.
        // We can verify this by driving data to a known value, then releasing,
        // and checking that the value is not being overdriven by the DUT.
        // We'll use a small capacitance model? No.
        // Let's just check that when we don't drive and rd=0, the data bus is 'z'.
        // In Icarus, we can check for 'z' using ===.
        if (data !== {WORD_LEN{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_10] Data bus is not high-impedance when rd is inactive. Got: %b", data);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 0;
        tb_data_out = 0;
        tb_data_drive = 0;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Test 1: read_inactive - Check that data bus is high-impedance when rd is not asserted
        $display("Test 1: Checking high-impedance when rd is inactive");
        check_high_impedance();

        // Test 2: read_active - Check that data bus drives output buffer when rd is asserted
        $display("Test 2: Checking data bus drives output buffer when rd is active");

        // First, we need to get some data into the output buffer.
        // We do this by writing data and waiting for a character to be received.
        // Write data 0xA5
        write_data(8'hA5);
        // Wait for the SPI transaction to complete and charreceived to toggle
        wait_char_received();

        // Now the output buffer should contain 0xA5 (the received data from miso, which is 0)
        // Actually, the received data depends on miso. We've been driving miso=0.
        // So the received data should be 0x00.
        // Let's write again with miso driven to a known pattern.
        // But we need to control miso during the transaction.
        // The SPI transaction shifts data in from miso. We can drive miso to a specific value
        // during the transaction. However, the transaction timing depends on prescaler.
        // For simplicity, let's just use the fact that after a write, the output buffer
        // contains whatever was shifted in from miso.
        // Since we drove miso=0, the received data is 0x00.
        // Let's check that reading gives 0x00.
        check_read_data(8'h00);

        // Now let's do another transaction with miso driven to 0x5A during the transaction.
        // We need to drive miso at the right time. The SPI master samples miso on the appropriate
        // clock edge based on mode. For mode 0 (CPOL=0, CPHA=0), data is sampled on the rising edge of sck.
        // We'll write data, then during the busy state, we'll drive miso with the desired value
        // at the appropriate times.
        // But this is complex. Instead, let's just verify the read functionality with the existing data.
        // The spec says: "The data output port drives the output buffer when read is asserted"
        // We've already verified that reading gives the output buffer contents.
        // Let's do another write with a different miso pattern to confirm.

        // For a more thorough test, let's drive miso with a specific pattern during the next transaction.
        // We'll write 0xFF, and during the transaction, we'll drive miso with 0x96 bit by bit.
        // Mode 0, MSB first: miso is sampled on rising edges of sck.
        // We need to synchronize with sck.
        // Let's write data and then drive miso accordingly.
        write_data(8'hFF);
        // Now the DUT is in busy state. We need to drive miso with 0x96 (MSB first: 1,0,0,1,0,1,1,0)
        // Wait for ss to go low (transaction start)
        @(negedge ss);
        // Now drive miso with the bits at the appropriate times.
        // For mode 0, CPOL=0, CPHA=0: sck is low when idle, data is sampled on rising edge.
        // We'll drive miso before each rising edge of sck.
        // Bit order: MSB first, so we drive 1,0,0,1,0,1,1,0
        // We need to wait for the first rising edge of sck.
        // Actually, for CPHA=0, the first data bit is sampled on the first rising edge of sck
        // after ss goes low. The master drives the first bit on mosi before the first sck edge.
        // We'll drive miso with the first bit before the first sck rising edge.
        // Let's just wait for sck edges and drive miso.
        // To simplify, we'll use a fork to monitor sck and drive miso.
        fork
            begin
                // Drive miso bits for 8 bits
                // MSB first: 0x96 = 10010110
                // Bit 7 (MSB): 1
                @(posedge sck); // This is the first sampling edge? Actually, for CPHA=0, the first rising edge of sck samples the first bit.
                // We need to drive miso before the sampling edge.
                // Let's drive miso at the negedge of sck before the rising edge.
                // But we're already at posedge. Let's restructure.
            end
        join_any
        // This is getting too complex. Let's simplify by just doing multiple writes with different miso values
        // and checking reads. But we need to control miso during the transaction.
        // Alternative: We can just verify that the read returns the output buffer contents
        // by doing a write, waiting for charreceived, then reading, and checking that the read value
        // matches what we expect based on miso.
        // Since we drove miso=0, the received data is 0x00. We already checked that.
        // Let's do another transaction where we drive miso with a known value using a simpler method.
        // We'll use a task to drive miso during the transaction.

        // Disable the fork
        disable fork;

        // Wait for the current transaction to complete
        wait_char_received();

        // Now let's do a transaction with miso driven to 0x5A
        // We'll create a task to handle this
        fork
            begin
                // Drive miso with 0x5A (MSB first: 0,1,0,1,1,0,1,0) for mode 0
                // Wait for ss to go low
                @(negedge ss);
                // For mode 0, CPOL=0, CPHA=0:
                // Data is sampled on rising edge of sck.
                // We'll drive miso on falling edge of sck to ensure setup time.
                // First bit (MSB) should be driven before the first rising edge.
                // The first rising edge occurs after ss goes low.
                // Let's drive the first bit immediately after ss goes low.
                miso = 1'b0; // MSB of 0x5A is 0
                // Wait for falling edge of sck (which occurs after the first rising edge)
                // Actually, for CPHA=0, the first rising edge of sck is the sampling edge for the first bit.
                // The master changes data on falling edge. So we should drive miso before the first rising edge.
                // Let's just wait for the first rising edge, then drive the next bits on falling edges.
                @(posedge sck); // First bit sampled
                // Now drive the remaining 7 bits on falling edges
                // Bit 6: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck); // sampled
                // Bit 5: 0
                @(negedge sck);
                miso = 1'b0;
                @(posedge sck);
                // Bit 4: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck);
                // Bit 3: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck);
                // Bit 2: 0
                @(negedge sck);
                miso = 1'b0;
                @(posedge sck);
                // Bit 1: 1
                @(negedge sck);
                miso = 1'b1;
                @(posedge sck);
                // Bit 0: 0
                @(negedge sck);
                miso = 1'b0;
                @(posedge sck); // Last bit sampled
                // Transaction should complete soon
            end
        join_none

        // Write data to trigger transaction
        write_data(8'hFF);
        // Wait for charreceived
        wait_char_received();
        // Now read and check that we got 0x5A
        check_read_data(8'h5A);

        // Test 3: read_inactive again after read
        $display("Test 3: Checking high-impedance after read");
        check_high_impedance();

        // Test 4: Multiple reads without intervening write
        $display("Test 4: Checking multiple reads return same data");
        // The output buffer should still contain 0x5A
        check_read_data(8'h5A);
        check_read_data(8'h5A);
        // Check high-impedance between reads
        check_high_impedance();

        // Test 5: Read after reset
        $display("Test 5: Checking behavior after reset");
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
        // After reset, output buffer should be 0
        check_read_data(8'h00);
        check_high_impedance();

        // All tests passed
        $display("PASS: [REQ_10]");
        $finish;
    end

endmodule
