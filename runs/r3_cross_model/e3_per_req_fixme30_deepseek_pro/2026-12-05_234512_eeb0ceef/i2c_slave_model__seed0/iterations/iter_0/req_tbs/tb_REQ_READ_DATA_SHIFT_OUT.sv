`timescale 1ns / 1ps

module tb_REQ_READ_DATA_SHIFT_OUT;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench variables
    reg tb_sda_drive;
    reg tb_sda_value;
    reg [7:0] expected_mem [0:3];  // Expected memory contents
    reg [7:0] expected_mem_do;
    reg [7:0] expected_mem_adr;
    reg [7:0] read_data_byte;
    integer i, j;
    reg [7:0] captured_byte;
    reg ack_bit;

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // SDA line control: DUT drives low, testbench drives low, pull-up otherwise
    assign sda = (tb_sda_drive) ? tb_sda_value : 1'bz;

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #5 scl = ~scl; // 100 kHz clock (10ns period)
    end

    // Task: Generate start condition
    task automatic gen_start();
        begin
            // Ensure bus is idle (both high)
            scl = 1'b1;
            tb_sda_drive = 1'b1;
            tb_sda_value = 1'b1;
            #10;
            // SDA goes low while SCL is high
            tb_sda_value = 1'b0;
            #10;
            // Then SCL goes low
            scl = 1'b0;
            #10;
        end
    endtask

    // Task: Generate stop condition
    task automatic gen_stop();
        begin
            // Ensure SCL is low, SDA is low
            scl = 1'b0;
            tb_sda_drive = 1'b1;
            tb_sda_value = 1'b0;
            #10;
            // SCL goes high
            scl = 1'b1;
            #10;
            // SDA goes high while SCL is high
            tb_sda_value = 1'b1;
            #10;
            // Release SDA
            tb_sda_drive = 1'b0;
            #10;
        end
    endtask

    // Task: Send a byte on SDA (MSB first) and optionally check ACK
    task automatic send_byte(input [7:0] data, input check_ack);
        integer k;
        begin
            for (k = 7; k >= 0; k = k - 1) begin
                // Drive data on falling edge of SCL
                @(negedge scl);
                tb_sda_drive = 1'b1;
                tb_sda_value = data[k];
                // Wait for rising edge
                @(posedge scl);
                #1; // Small delay for hold time
            end
            // Release SDA for ACK bit
            @(negedge scl);
            tb_sda_drive = 1'b0;
            @(posedge scl);
            #1;
            if (check_ack) begin
                // Sample ACK bit (DUT should pull SDA low)
                if (sda !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK not received");
                end
            end
            @(negedge scl);
        end
    endtask

    // Task: Receive a byte from DUT and generate ACK/NACK
    task automatic receive_byte(output [7:0] data, input send_ack);
        integer k;
        begin
            data = 8'h00;
            for (k = 7; k >= 0; k = k - 1) begin
                @(negedge scl);
                // Wait for data to be stable
                #2;
                @(posedge scl);
                #1;
                data[k] = sda;
            end
            // Send ACK or NACK
            @(negedge scl);
            tb_sda_drive = 1'b1;
            tb_sda_value = send_ack ? 1'b0 : 1'b1;
            @(posedge scl);
            #1;
            @(negedge scl);
            tb_sda_drive = 1'b0;
        end
    endtask

    // Task: Write a byte to a specific memory address
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        begin
            gen_start();
            // Send device address with write bit (0)
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Send data
            send_byte(data, 1);
            gen_stop();
            // Update expected memory
            if (addr < 4) begin
                expected_mem[addr] = data;
            end
            #20; // Wait for stop to be processed
        end
    endtask

    // Task: Read a byte from current memory address
    task automatic read_byte(input send_ack, output [7:0] data);
        begin
            receive_byte(data, send_ack);
        end
    endtask

    // Task: Start a read operation from a specific memory address
    task automatic start_read(input [7:0] addr);
        begin
            gen_start();
            // Send device address with write bit (0) to set memory address
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Generate repeated start
            gen_start();
            // Send device address with read bit (1)
            send_byte({I2C_ADR, 1'b1}, 1);
        end
    endtask

    // Task: End a read operation
    task automatic end_read();
        begin
            gen_stop();
            #20;
        end
    endtask

    // Task: Check that DUT memory matches expected memory
    task automatic check_memory();
        begin
            for (i = 0; i < 4; i = i + 1) begin
                if (dut.mem[i] !== expected_mem[i]) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Memory mismatch at address %0d: expected %h, got %h",
                           i, expected_mem[i], dut.mem[i]);
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize testbench signals
        tb_sda_drive = 1'b0;
        tb_sda_value = 1'b1;
        scl = 1'b1;

        // Initialize expected memory to known values
        expected_mem[0] = 8'h00;
        expected_mem[1] = 8'h00;
        expected_mem[2] = 8'h00;
        expected_mem[3] = 8'h00;

        // Wait for DUT to settle
        #100;

        // ------------------------------------------------------------
        // Test 1: read_data_shift - Verify data is shifted out correctly
        // ------------------------------------------------------------
        $display("Test 1: read_data_shift - Verify data shift out");

        // Write known data to memory addresses 0-3
        write_mem(8'h00, 8'hA5);
        write_mem(8'h01, 8'h5A);
        write_mem(8'h02, 8'h3C);
        write_mem(8'h03, 8'hC3);

        // Start read from address 0
        start_read(8'h00);

        // Read first byte (should be 0xA5)
        read_byte(1, captured_byte);
        if (captured_byte !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] First read byte mismatch: expected 0xA5, got 0x%h", captured_byte);
        end

        // Read second byte (should be 0x5A)
        read_byte(1, captured_byte);
        if (captured_byte !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Second read byte mismatch: expected 0x5A, got 0x%h", captured_byte);
        end

        // Read third byte (should be 0x3C)
        read_byte(1, captured_byte);
        if (captured_byte !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Third read byte mismatch: expected 0x3C, got 0x%h", captured_byte);
        end

        // Read fourth byte (should be 0xC3)
        read_byte(1, captured_byte);
        if (captured_byte !== 8'hC3) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Fourth read byte mismatch: expected 0xC3, got 0x%h", captured_byte);
        end

        end_read();

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: read_data_complete_valid - Verify ACK after valid address
        // ------------------------------------------------------------
        $display("Test 2: read_data_complete_valid - Verify ACK for valid address range");

        // Write new data
        write_mem(8'h00, 8'h11);
        write_mem(8'h01, 8'h22);
        write_mem(8'h02, 8'h33);
        write_mem(8'h03, 8'h44);

        // Start read from address 0
        start_read(8'h00);

        // Read all 4 bytes with ACK (valid addresses 0-3)
        for (i = 0; i < 4; i = i + 1) begin
            read_byte(1, captured_byte);
            if (captured_byte !== expected_mem[i]) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid range read mismatch at byte %0d: expected %h, got %h",
                       i, expected_mem[i], captured_byte);
            end
        end

        end_read();

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: read_data_complete_invalid - Verify behavior when address exceeds valid range
        // ------------------------------------------------------------
        $display("Test 3: read_data_complete_invalid - Verify behavior for invalid address range");

        // Write data to all 4 addresses
        write_mem(8'h00, 8'hAA);
        write_mem(8'h01, 8'hBB);
        write_mem(8'h02, 8'hCC);
        write_mem(8'h03, 8'hDD);

        // Start read from address 0
        start_read(8'h00);

        // Read bytes 0-3 (valid range) - should get ACK
        for (i = 0; i < 4; i = i + 1) begin
            read_byte(1, captured_byte);
            if (captured_byte !== expected_mem[i]) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Pre-invalid range read mismatch at byte %0d: expected %h, got %h",
                       i, expected_mem[i], captured_byte);
            end
        end

        // Now read one more byte - address should be 4 (invalid, >= 4)
        // According to spec: "acknowledges if the memory address is still within the valid range"
        // For invalid address, DUT should NOT acknowledge (NACK)
        // We'll send NACK from master side and check that DUT doesn't drive SDA low
        // Actually, the spec says DUT acknowledges if address is valid. For invalid, it should not ACK.
        // Let's try to read and see if we get a NACK (SDA high during ACK bit)
        
        // Attempt to read byte at invalid address (4)
        // We'll send NACK to terminate, but also check DUT behavior
        begin
            integer k;
            // Receive 8 bits
            captured_byte = 8'h00;
            for (k = 7; k >= 0; k = k - 1) begin
                @(negedge scl);
                #2;
                @(posedge scl);
                #1;
                captured_byte[k] = sda;
            end
            // Now check ACK bit: DUT should NOT drive SDA low (should be high/NACK)
            @(negedge scl);
            tb_sda_drive = 1'b0; // Release SDA
            @(posedge scl);
            #1;
            // Sample SDA - it should be high (NACK from DUT, or just not driven low)
            // According to spec, DUT acknowledges only if address is valid.
            // For invalid address, DUT should not acknowledge, meaning SDA stays high.
            if (sda !== 1'b1 && sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected NACK (SDA high) for invalid address, but SDA is %b", sda);
            end
            @(negedge scl);
        end

        end_read();

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: Verify memory address increment after each read byte
        // ------------------------------------------------------------
        $display("Test 4: Verify memory address increment");

        // Write unique data to each address
        write_mem(8'h00, 8'h01);
        write_mem(8'h01, 8'h02);
        write_mem(8'h02, 8'h03);
        write_mem(8'h03, 8'h04);

        // Start read from address 1
        start_read(8'h01);

        // Read byte from address 1
        read_byte(1, captured_byte);
        if (captured_byte !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Address increment test: expected 0x02 from addr 1, got 0x%h", captured_byte);
        end

        // Read byte from address 2
        read_byte(1, captured_byte);
        if (captured_byte !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Address increment test: expected 0x03 from addr 2, got 0x%h", captured_byte);
        end

        // Read byte from address 3
        read_byte(1, captured_byte);
        if (captured_byte !== 8'h04) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Address increment test: expected 0x04 from addr 3, got 0x%h", captured_byte);
        end

        end_read();

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: Verify mem_do is loaded correctly before shift out
        // ------------------------------------------------------------
        $display("Test 5: Verify mem_do loading before shift out");

        // Write specific pattern
        write_mem(8'h02, 8'h7E);

        // Start read from address 2
        start_read(8'h02);

        // Check that mem_do is loaded with correct value before first bit is shifted
        // We can observe this indirectly by reading the byte
        read_byte(1, captured_byte);
        if (captured_byte !== 8'h7E) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] mem_do loading test: expected 0x7E, got 0x%h", captured_byte);
        end

        end_read();

        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: Verify shift register operation during read
        // ------------------------------------------------------------
        $display("Test 6: Verify shift register bit-by-bit during read");

        // Write data with alternating bits for easy verification
        write_mem(8'h00, 8'h55); // 01010101

        // Start read from address 0
        start_read(8'h00);

        // Capture each bit manually and verify shift order (MSB first)
        begin
            reg [7:0] bit_pattern;
            integer k;
            bit_pattern = 8'h00;
            for (k = 7; k >= 0; k = k - 1) begin
                @(negedge scl);
                #2;
                @(posedge scl);
                #1;
                bit_pattern[k] = sda;
            end
            if (bit_pattern !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Bit-by-bit shift test: expected 0x55, got 0x%h", bit_pattern);
            end
            // Send ACK
            @(negedge scl);
            tb_sda_drive = 1'b1;
            tb_sda_value = 1'b0;
            @(posedge scl);
            #1;
            @(negedge scl);
            tb_sda_drive = 1'b0;
        end

        end_read();

        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // Test 7: Verify state transitions during read
        // ------------------------------------------------------------
        $display("Test 7: Verify state transitions during read operation");

        // Write data
        write_mem(8'h00, 8'hFF);

        // Start read
        start_read(8'h00);

        // After address ACK, DUT should be in 'data' state
        // We can't directly observe state, but we can verify behavior
        // Read a byte
        read_byte(1, captured_byte);
        if (captured_byte !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] State transition test: expected 0xFF, got 0x%h", captured_byte);
        end

        end_read();

        $display("Test 7 PASSED");

        // ------------------------------------------------------------
        // Test 8: Multiple sequential reads with NACK on last byte
        // ------------------------------------------------------------
        $display("Test 8: Sequential reads with NACK on last byte");

        write_mem(8'h00, 8'h10);
        write_mem(8'h01, 8'h20);
        write_mem(8'h02, 8'h30);
        write_mem(8'h03, 8'h40);

        start_read(8'h00);

        // Read first three bytes with ACK
        read_byte(1, captured_byte);
        if (captured_byte !== 8'h10) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Sequential read byte 0: expected 0x10, got 0x%h", captured_byte);
        end

        read_byte(1, captured_byte);
        if (captured_byte !== 8'h20) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Sequential read byte 1: expected 0x20, got 0x%h", captured_byte);
        end

        read_byte(1, captured_byte);
        if (captured_byte !== 8'h30) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Sequential read byte 2: expected 0x30, got 0x%h", captured_byte);
        end

        // Read last byte with NACK
        read_byte(0, captured_byte);
        if (captured_byte !== 8'h40) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Sequential read byte 3: expected 0x40, got 0x%h", captured_byte);
        end

        end_read();

        $display("Test 8 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Simulation timeout - tests did not complete");
    end

endmodule
