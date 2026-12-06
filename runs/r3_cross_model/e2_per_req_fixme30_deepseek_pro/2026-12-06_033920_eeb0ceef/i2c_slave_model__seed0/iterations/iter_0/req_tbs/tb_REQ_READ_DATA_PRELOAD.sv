`timescale 1ns / 1ps

module tb_REQ_READ_DATA_PRELOAD;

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
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period
    localparam HALF_PERIOD = CLK_PERIOD / 2;

    // Test control
    integer test_pass;
    integer test_fail;

    // Expected memory model
    reg [7:0] expected_mem [0:3];
    reg [7:0] expected_mem_adr;
    reg [7:0] expected_mem_do;
    reg expected_rw;

    // Task to generate a start condition
    task automatic i2c_start();
        begin
            // Ensure bus is idle (both high)
            sda_out_en = 1'b1;
            sda_out_val = 1'b1;
            scl = 1'b1;
            #(HALF_PERIOD);
            // SDA goes low while SCL is high
            sda_out_val = 1'b0;
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask

    // Task to generate a stop condition
    task automatic i2c_stop();
        begin
            // Ensure SCL is low, SDA is low
            scl = 1'b0;
            sda_out_en = 1'b1;
            sda_out_val = 1'b0;
            #(HALF_PERIOD);
            // SCL goes high
            scl = 1'b1;
            #(HALF_PERIOD);
            // SDA goes high while SCL is high
            sda_out_val = 1'b1;
            #(HALF_PERIOD);
            // Release SDA
            sda_out_en = 1'b0;
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask

    // Task to send a byte and optionally check ACK
    task automatic i2c_send_byte(input [7:0] data, output reg ack_received);
        integer i;
        begin
            ack_received = 1'b0;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_out_en = 1'b1;
                sda_out_val = data[i];
                #(HALF_PERIOD / 2);
                scl = 1'b1;
                #(HALF_PERIOD);
                scl = 1'b0;
                #(HALF_PERIOD / 2);
            end
            // Release SDA for ACK
            sda_out_en = 1'b0;
            #(HALF_PERIOD / 2);
            scl = 1'b1;
            #(HALF_PERIOD / 4);
            // Sample ACK bit (should be low)
            ack_received = (sda_in == 1'b0);
            #(HALF_PERIOD * 3 / 4);
            scl = 1'b0;
            #(HALF_PERIOD / 2);
        end
    endtask

    // Task to read a byte from DUT and optionally send ACK/NACK
    task automatic i2c_read_byte(output reg [7:0] data, input reg send_ack);
        integer i;
        begin
            data = 8'h00;
            sda_out_en = 1'b0; // Release SDA
            for (i = 7; i >= 0; i = i - 1) begin
                #(HALF_PERIOD / 2);
                scl = 1'b1;
                #(HALF_PERIOD / 4);
                data[i] = sda_in;
                #(HALF_PERIOD * 3 / 4);
                scl = 1'b0;
                #(HALF_PERIOD / 2);
            end
            // Send ACK/NACK
            sda_out_en = 1'b1;
            sda_out_val = send_ack ? 1'b0 : 1'b1;
            #(HALF_PERIOD / 2);
            scl = 1'b1;
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD / 2);
            sda_out_en = 1'b0;
        end
    endtask

    // Task to perform a complete write transaction
    task automatic i2c_write(input [7:0] mem_addr, input [7:0] write_data);
        reg ack;
        begin
            i2c_start();
            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address during write setup");
            end
            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address during write setup");
            end
            // Send data
            i2c_send_byte(write_data, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on data during write setup");
            end
            i2c_stop();
            // Update expected memory
            expected_mem[mem_addr[1:0]] = write_data;
        end
    endtask

    // Task to perform a read transaction and check preloaded data
    task automatic i2c_read_check_preload(input [7:0] mem_addr, input [7:0] expected_data);
        reg ack;
        reg [7:0] read_data;
        begin
            i2c_start();
            // Send device address with write bit (0) to set memory address
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address during read address setup");
            end
            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address during read address setup");
            end
            // Now perform repeated start for read
            i2c_start();
            // Send device address with read bit (1)
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address during read operation");
            end
            // Read data byte
            i2c_read_byte(read_data, 1'b0); // Send NACK after read
            i2c_stop();
            // Check if read data matches expected
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch. Expected: %h, Got: %h", expected_data, read_data);
            end
        end
    endtask

    // Task to perform a read transaction and check preloaded data with ACK (for multiple reads)
    task automatic i2c_read_check_preload_ack(input [7:0] mem_addr, input [7:0] expected_data, output reg [7:0] read_data);
        reg ack;
        begin
            i2c_start();
            // Send device address with write bit (0) to set memory address
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address during read address setup");
            end
            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address during read address setup");
            end
            // Now perform repeated start for read
            i2c_start();
            // Send device address with read bit (1)
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address during read operation");
            end
            // Read data byte
            i2c_read_byte(read_data, 1'b1); // Send ACK after read (for sequential reads)
            // Check if read data matches expected
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch. Expected: %h, Got: %h", expected_data, read_data);
            end
        end
    endtask

    // Task to read a byte and send NACK then stop (for last byte in sequence)
    task automatic i2c_read_last_byte(output reg [7:0] read_data);
        begin
            i2c_read_byte(read_data, 1'b0); // Send NACK
            i2c_stop();
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 1'b0;
        sda_out_en = 1'b0;
        sda_out_val = 1'b0;
        test_pass = 0;
        test_fail = 0;

        // Initialize expected memory
        expected_mem[0] = 8'h00;
        expected_mem[1] = 8'h00;
        expected_mem[2] = 8'h00;
        expected_mem[3] = 8'h00;

        // Wait for initial stabilization
        #1000;

        $display("=== Starting REQ_READ_DATA_PRELOAD Tests ===");

        // Test 1: Basic read preload - write data to memory, then read it back
        $display("Test 1: Basic read preload from address 0");
        i2c_write(8'h00, 8'hA5);
        i2c_read_check_preload(8'h00, 8'hA5);
        $display("Test 1 PASSED");

        // Test 2: Read preload from different address
        $display("Test 2: Read preload from address 1");
        i2c_write(8'h01, 8'h3C);
        i2c_read_check_preload(8'h01, 8'h3C);
        $display("Test 2 PASSED");

        // Test 3: Read preload from address 2
        $display("Test 3: Read preload from address 2");
        i2c_write(8'h02, 8'h7E);
        i2c_read_check_preload(8'h02, 8'h7E);
        $display("Test 3 PASSED");

        // Test 4: Read preload from address 3
        $display("Test 4: Read preload from address 3");
        i2c_write(8'h03, 8'h99);
        i2c_read_check_preload(8'h03, 8'h99);
        $display("Test 4 PASSED");

        // Test 5: Verify preload updates after write to same address
        $display("Test 5: Preload update after write to same address");
        i2c_write(8'h00, 8'h11);
        i2c_read_check_preload(8'h00, 8'h11);
        $display("Test 5 PASSED");

        // Test 6: Verify preload with all zeros
        $display("Test 6: Preload with all zeros");
        i2c_write(8'h01, 8'h00);
        i2c_read_check_preload(8'h01, 8'h00);
        $display("Test 6 PASSED");

        // Test 7: Verify preload with all ones
        $display("Test 7: Preload with all ones");
        i2c_write(8'h02, 8'hFF);
        i2c_read_check_preload(8'h02, 8'hFF);
        $display("Test 7 PASSED");

        // Test 8: Sequential reads to verify preload updates between reads
        $display("Test 8: Sequential reads with preload updates");
        begin
            reg ack;
            reg [7:0] read_data0, read_data1;
            // Write two different values to consecutive addresses
            i2c_write(8'h00, 8'h55);
            i2c_write(8'h01, 8'hAA);
            // Now read from address 0, then address 1 in sequence
            i2c_start();
            // Set address to 0
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address");
            i2c_send_byte(8'h00, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address");
            // Repeated start for read
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address for read");
            // Read first byte with ACK
            i2c_read_byte(read_data0, 1'b1);
            if (read_data0 !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] First sequential read mismatch. Expected: 55, Got: %h", read_data0);
            end
            // Read second byte with NACK and stop
            i2c_read_byte(read_data1, 1'b0);
            if (read_data1 !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Second sequential read mismatch. Expected: AA, Got: %h", read_data1);
            end
            i2c_stop();
        end
        $display("Test 8 PASSED");

        // Test 9: Verify preload after repeated start without stop
        $display("Test 9: Preload after repeated start");
        begin
            reg ack;
            reg [7:0] read_data;
            i2c_write(8'h03, 8'hC3);
            i2c_start();
            // Set address to 3
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address");
            i2c_send_byte(8'h03, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address");
            // Repeated start for read
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address for read");
            i2c_read_byte(read_data, 1'b0);
            if (read_data !== 8'hC3) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Repeated start read mismatch. Expected: C3, Got: %h", read_data);
            end
            i2c_stop();
        end
        $display("Test 9 PASSED");

        // Test 10: Verify preload with alternating bit patterns
        $display("Test 10: Preload with alternating bits (0xAA, 0x55)");
        i2c_write(8'h00, 8'hAA);
        i2c_read_check_preload(8'h00, 8'hAA);
        i2c_write(8'h00, 8'h55);
        i2c_read_check_preload(8'h00, 8'h55);
        $display("Test 10 PASSED");

        // Test 11: Verify preload after multiple writes to different addresses
        $display("Test 11: Preload after multiple writes");
        i2c_write(8'h00, 8'h12);
        i2c_write(8'h01, 8'h34);
        i2c_write(8'h02, 8'h56);
        i2c_write(8'h03, 8'h78);
        i2c_read_check_preload(8'h00, 8'h12);
        i2c_read_check_preload(8'h01, 8'h34);
        i2c_read_check_preload(8'h02, 8'h56);
        i2c_read_check_preload(8'h03, 8'h78);
        $display("Test 11 PASSED");

        // Test 12: Verify preload with address wrapping (only 2 LSBs used)
        $display("Test 12: Preload with address wrapping");
        i2c_write(8'h04, 8'hAB); // Should map to address 0
        i2c_read_check_preload(8'h00, 8'hAB);
        i2c_write(8'h05, 8'hCD); // Should map to address 1
        i2c_read_check_preload(8'h01, 8'hCD);
        $display("Test 12 PASSED");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10ms timeout
        $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Simulation timeout - tests did not complete");
    end

endmodule
