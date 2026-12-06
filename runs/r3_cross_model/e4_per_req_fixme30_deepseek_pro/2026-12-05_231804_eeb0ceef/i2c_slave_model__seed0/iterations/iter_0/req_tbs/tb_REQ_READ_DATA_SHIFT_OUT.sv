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
    wire sda_in;
    reg sda_out_en;
    reg sda_out_val;

    // Tri-state buffer for SDA
    assign sda = sda_out_en ? sda_out_val : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #5000 scl = ~scl; // 100 kHz clock (10us period)
    end

    // Test control
    initial begin
        // Initialize signals
        sda_out_en = 1'b0;
        sda_out_val = 1'b1;
        tb_sda_drive = 1'b0;
        tb_sda_value = 1'b1;

        // Wait for initial stabilization
        #10000;

        // Run tests
        test_read_data_shift();
        test_read_data_complete_valid();
        test_read_data_complete_invalid();

        // All tests passed
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end

    // Task to generate start condition
    task automatic gen_start();
        begin
            // Ensure SCL is high
            @(posedge scl);
            #1000; // Setup time
            sda_out_en = 1'b1;
            sda_out_val = 1'b0; // SDA high to low while SCL high
            #5000; // Hold time
            sda_out_en = 1'b0;
            #1000;
        end
    endtask

    // Task to generate stop condition
    task automatic gen_stop();
        begin
            // Ensure SCL is low first
            @(negedge scl);
            #1000;
            sda_out_en = 1'b1;
            sda_out_val = 1'b0;
            #1000;
            @(posedge scl);
            #1000;
            sda_out_val = 1'b1; // SDA low to high while SCL high
            #5000;
            sda_out_en = 1'b0;
            #1000;
        end
    endtask

    // Task to send a byte (8 bits) and optionally check ACK
    task automatic send_byte(input [7:0] data, input check_ack);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                sda_out_en = 1'b1;
                sda_out_val = data[i];
                #1000;
                @(posedge scl);
                #1000;
            end
            // Release SDA for ACK
            @(negedge scl);
            sda_out_en = 1'b0;
            #1000;
            @(posedge scl);
            #1000;
            if (check_ack) begin
                // Check ACK (SDA should be low during ACK bit)
                if (sda_in !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK (SDA low) but got %b", sda_in);
                end
            end
            @(negedge scl);
            #1000;
        end
    endtask

    // Task to read a byte from DUT and optionally send ACK/NACK
    task automatic read_byte(output [7:0] data, input send_ack);
        integer i;
        begin
            data = 8'h00;
            // Release SDA for slave to drive
            sda_out_en = 1'b0;
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                @(posedge scl);
                #1000;
                data[i] = sda_in;
            end
            // Send ACK or NACK
            @(negedge scl);
            #1000;
            sda_out_en = 1'b1;
            sda_out_val = send_ack ? 1'b0 : 1'b1;
            #1000;
            @(posedge scl);
            #1000;
            @(negedge scl);
            #1000;
            sda_out_en = 1'b0;
        end
    endtask

    // Task to write to DUT memory at a specific address
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        begin
            // Start condition
            gen_start();
            // Send device address with write bit (0)
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Send data
            send_byte(data, 1);
            // Stop condition
            gen_stop();
            #20000; // Wait for DUT to process
        end
    endtask

    // Task to initiate read from DUT memory at a specific address
    task automatic start_read(input [7:0] addr);
        begin
            // Start condition
            gen_start();
            // Send device address with write bit (0) to set memory address
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Stop condition
            gen_stop();
            #20000;
            // Start condition for read
            gen_start();
            // Send device address with read bit (1)
            send_byte({I2C_ADR, 1'b1}, 1);
        end
    endtask

    // Test: read_data_shift
    // Verify that during a read operation, the DUT shifts out data from mem_do
    // on each SCL cycle, and the byte is correctly received.
    task automatic test_read_data_shift();
        reg [7:0] read_data;
        reg [7:0] expected_data;
        integer i;
        begin
            $display("Running test_read_data_shift...");

            // Initialize memory with known values
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            write_mem(8'h02, 8'h3C);
            write_mem(8'h03, 8'hC3);

            // Start read from address 0x00
            start_read(8'h00);

            // Read first byte (should be 0xA5)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'hA5;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read second byte (should be 0x5A)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h5A;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read third byte (should be 0x3C)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h3C;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read fourth byte (should be 0xC3)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'hC3;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Stop condition
            gen_stop();
            #20000;

            $display("test_read_data_shift PASSED");
        end
    endtask

    // Test: read_data_complete_valid
    // Verify that when a byte is complete and memory address is within valid range (0-3),
    // the DUT transitions to data_ack and acknowledges.
    task automatic test_read_data_complete_valid();
        reg [7:0] read_data;
        reg [7:0] expected_data;
        begin
            $display("Running test_read_data_complete_valid...");

            // Initialize memory
            write_mem(8'h00, 8'h11);
            write_mem(8'h01, 8'h22);
            write_mem(8'h02, 8'h33);
            write_mem(8'h03, 8'h44);

            // Start read from address 0x00
            start_read(8'h00);

            // Read first byte (address 0x00, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h11;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read second byte (address 0x01, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h22;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read third byte (address 0x02, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h33;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read fourth byte (address 0x03, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h44;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Stop condition
            gen_stop();
            #20000;

            $display("test_read_data_complete_valid PASSED");
        end
    endtask

    // Test: read_data_complete_invalid
    // Verify that when a byte is complete and memory address is outside valid range (>=4),
    // the DUT does not acknowledge (NACK) or behaves as specified.
    task automatic test_read_data_complete_invalid();
        reg [7:0] read_data;
        reg [7:0] expected_data;
        reg sda_val_during_ack;
        begin
            $display("Running test_read_data_complete_invalid...");

            // Initialize memory
            write_mem(8'h00, 8'hAA);
            write_mem(8'h01, 8'hBB);
            write_mem(8'h02, 8'hCC);
            write_mem(8'h03, 8'hDD);

            // Start read from address 0x00
            start_read(8'h00);

            // Read bytes until we exceed valid range (address 0-3)
            // Read byte 0 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hAA;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 0 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read byte 1 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hBB;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 1 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read byte 2 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hCC;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 2 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read byte 3 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hDD;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 3 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Now address should be 4 (invalid)
            // Read next byte - DUT should not acknowledge (NACK)
            // We'll read the byte but check that DUT does not drive SDA low for ACK
            // Actually, according to spec, DUT acknowledges if memory address is still within valid range.
            // For invalid range, it should not acknowledge.
            // We'll read the byte and send NACK from master, but also check DUT behavior.
            
            // Read byte 4 (invalid address)
            // Release SDA for slave to drive data
            sda_out_en = 1'b0;
            for (integer i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                @(posedge scl);
                #1000;
                read_data[i] = sda_in;
            end
            // Now check ACK bit - DUT should NOT drive SDA low (should be high-Z or high)
            @(negedge scl);
            #1000;
            // Release SDA and check if DUT drives it low
            sda_out_en = 1'b0;
            #1000;
            @(posedge scl);
            #1000;
            sda_val_during_ack = sda_in;
            // According to spec, for invalid address, DUT should not acknowledge
            // SDA should be high (not driven low by DUT)
            if (sda_val_during_ack !== 1'b1 && sda_val_during_ack !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] DUT acknowledged invalid memory address. SDA was %b", sda_val_during_ack);
            end
            @(negedge scl);
            #1000;

            // Stop condition
            gen_stop();
            #20000;

            $display("test_read_data_complete_invalid PASSED");
        end
    endtask

endmodule
