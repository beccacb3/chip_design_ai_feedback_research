`timescale 1ns / 1ps

module tb_i2c_slave_model;
    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg        scl;
    wire       sda;
    reg        sda_out_en;
    reg        sda_out_val;
    wire       sda_in;

    // Tri-state buffer for SDA with weak pull-up
    assign sda = sda_out_en ? sda_out_val : 1'bz;
    assign sda_in = sda;
    // Weak pull-up to ensure floating SDA reads as high
    pullup (sda);

    // Clock generation
    localparam CLK_HALF = 500; // 1 MHz I2C clock (500ns half-period)
    localparam T_HOLD   = 250; // Data hold time after SCL falling edge

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Testbench state
    reg [7:0] expected_mem [0:3];
    integer   i;

    // Task: Generate start condition
    // SDA transitions high->low while SCL is high
    task automatic i2c_start;
        begin
            sda_out_en = 1;
            sda_out_val = 1;
            scl = 1;
            #(CLK_HALF);
            sda_out_val = 0;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Generate stop condition
    // SDA transitions low->high while SCL is high
    task automatic i2c_stop;
        begin
            sda_out_en = 1;
            sda_out_val = 0;
            scl = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            sda_out_val = 1;
            #(CLK_HALF);
            sda_out_en = 0;
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Send a byte and check for ACK
    // Returns 0 if ACK received, 1 if NACK
    task automatic i2c_send_byte(input [7:0] data, output reg ack);
        integer j;
        begin
            sda_out_en = 1;
            for (j = 7; j >= 0; j = j - 1) begin
                sda_out_val = data[j];
                #(T_HOLD);
                scl = 1;
                #(CLK_HALF);
                scl = 0;
                #(CLK_HALF - T_HOLD);
            end
            // Release SDA for ACK
            sda_out_en = 0;
            // Wait for DUT to evaluate address and drive SDA
            // Sample ACK late in SCL high period to allow DUT internal delays (#1/#2) to settle
            #(T_HOLD);
            scl = 1;
            // Sample near end of SCL high (allow DUT internal delays to settle)
            #(CLK_HALF - 10);
            ack = sda_in;
            #(10);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Receive a byte and send ACK/NACK
    // send_ack=0: master sends ACK (pulls SDA low)
    // send_ack=1: master sends NACK (leaves SDA high)
    task automatic i2c_recv_byte(input reg send_ack, output reg [7:0] data);
        integer j;
        begin
            sda_out_en = 0;
            data = 0;
            for (j = 7; j >= 0; j = j - 1) begin
                scl = 1;
                #(CLK_HALF/2);
                data[j] = sda_in;
                #(CLK_HALF/2);
                scl = 0;
                #(CLK_HALF);
            end
            // Send ACK/NACK
            sda_out_en = 1;
            sda_out_val = send_ack ? 1'b0 : 1'b1;
            #(T_HOLD);
            scl = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
            sda_out_en = 0;
        end
    endtask

    // Task: Write a byte to DUT memory via I2C
    task automatic i2c_write_byte(input [7:0] mem_addr, input [7:0] data);
        reg ack;
        reg [1:0] addr_lsb;
        begin
            i2c_start();
            // Send device address + write
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address write");
            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on memory address");
            // Send data
            i2c_send_byte(data, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on data write");
            i2c_stop();
            // Update expected memory (only lower 2 bits used for 4-byte memory)
            addr_lsb = mem_addr[1:0];
            expected_mem[addr_lsb] = data;
        end
    endtask

    // Task: Read a byte from DUT memory via I2C
    // Performs a write to set memory address, then a read
    task automatic i2c_read_byte(input [7:0] mem_addr, output reg [7:0] data);
        reg ack;
        begin
            // First, set memory address with a write operation (no data)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address for read setup");
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on memory address for read setup");
            i2c_stop();

            // Now read
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address read");
            i2c_recv_byte(1'b1, data); // Master sends NACK after last byte
            i2c_stop();
        end
    endtask

    // Task: Check DUT memory content against expected values
    task automatic check_memory();
        reg [7:0] read_data;
        integer k;
        reg [7:0] k_byte;
        begin
            for (k = 0; k < 4; k = k + 1) begin
                k_byte = k[7:0];
                i2c_read_byte(k_byte, read_data);
                if (read_data !== expected_mem[k]) begin
                    $fatal(1, "FAIL: Memory mismatch at address %0d. Expected %h, got %h",
                           k, expected_mem[k], read_data);
                end
            end
        end
    endtask

    // Test 1: Wrong address (should receive NACK)
    task automatic test_wrong_address();
        reg ack;
        begin
            i2c_start();
            i2c_send_byte({7'b111_1111, 1'b0}, ack);
            if (ack !== 1'b1) $fatal(1, "FAIL: ACK received for wrong address");
            i2c_stop();
        end
    endtask

    // Test 2: Repeated start
    task automatic test_repeated_start();
        reg ack;
        reg [7:0] data;
        begin
            // Write address phase
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address (repeated start test)");
            i2c_send_byte(8'h00, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on memory address (repeated start test)");

            // Repeated start (no stop before this)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address after repeated start");
            i2c_recv_byte(1'b1, data);
            i2c_stop();
        end
    endtask

    // Test 3: Start/stop detection robustness
    task automatic test_start_stop_robustness();
        reg ack;
        begin
            // Ensure bus is idle
            sda_out_en = 1;
            sda_out_val = 1;
            scl = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);

            // Generate a valid start condition
            i2c_start();
            // Send address, should get ACK if start detected
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: Start condition not detected properly");
            i2c_stop();
        end
    endtask

    // Test 4: Consecutive writes (sequential data bytes after memory address)
    task automatic test_consecutive_writes();
        reg ack;
        begin
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address (consecutive writes)");
            i2c_send_byte(8'h00, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on memory address (consecutive writes)");
            i2c_send_byte(8'hAA, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on first data byte (consecutive writes)");
            expected_mem[0] = 8'hAA;
            i2c_send_byte(8'hBB, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on second data byte (consecutive writes)");
            expected_mem[1] = 8'hBB;
            i2c_stop();
        end
    endtask

    // Test 5: Read after write to same address
    task automatic test_read_after_write();
        reg [7:0] data;
        begin
            i2c_write_byte(8'h02, 8'h5A);
            i2c_read_byte(8'h02, data);
            if (data !== 8'h5A) $fatal(1, "FAIL: Read after write mismatch. Expected 5A, got %h", data);
        end
    endtask

    // Test 6: All memory addresses
    task automatic test_all_addresses();
        begin
            // Write unique values to all addresses
            i2c_write_byte(8'h00, 8'h11);
            i2c_write_byte(8'h01, 8'h22);
            i2c_write_byte(8'h02, 8'h33);
            i2c_write_byte(8'h03, 8'h44);
            // Read back and verify
            check_memory();
        end
    endtask

    // Test 7: Read with NACK from master
    task automatic test_read_with_nack();
        reg ack;
        reg [7:0] data;
        begin
            // Set address
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address (read with NACK)");
            i2c_send_byte(8'h00, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on memory address (read with NACK)");
            i2c_stop();
            // Read with NACK
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on read address");
            i2c_recv_byte(1'b1, data); // NACK after byte
            i2c_stop();
        end
    endtask

    // Test 8: Stop during transfer (reset behavior)
    task automatic test_stop_during_transfer();
        reg ack;
        begin
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address (stop during transfer)");
            // Send only 4 bits of memory address then stop
            sda_out_en = 1;
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            // Now stop
            i2c_stop();
            // After stop, should be able to start new transaction
            i2c_write_byte(8'h00, 8'hCC);
        end
    endtask

    // Test 9: Start during transfer (reset behavior)
    task automatic test_start_during_transfer();
        reg ack;
        begin
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK on device address (start during transfer)");
            // Send 4 bits of memory address then start without stop
            sda_out_en = 1;
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            sda_out_val = 0;
            #(T_HOLD);
            scl = 1; #(CLK_HALF); scl = 0; #(CLK_HALF);
            // Now start without stop
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: No ACK after start during transfer");
            i2c_stop();
        end
    endtask

    // Test 10: Address wrapping (4-byte memory, upper address bits ignored)
    task automatic test_address_wrapping();
        reg [7:0] data;
        begin
            // Write to address 4 (should map to 0)
            i2c_write_byte(8'h04, 8'h77);
            // Read address 0
            i2c_read_byte(8'h00, data);
            if (data !== 8'h77) $fatal(1, "FAIL: Address wrapping failed. Expected 77, got %h", data);
            expected_mem[0] = 8'h77;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        scl = 0;
        sda_out_en = 0;
        sda_out_val = 0;
        for (i = 0; i < 4; i = i + 1) expected_mem[i] = 8'h00;

        // Wait for DUT initialization
        #1000;

        $display("=== I2C Slave Model Testbench ===");

        // Test 1: Wrong address
        $display("Test 1: Wrong address (no ACK)");
        test_wrong_address();

        // Test 2: Write and read single byte
        $display("Test 2: Write and read single byte");
        i2c_write_byte(8'h00, 8'hA5);
        check_memory();

        // Test 3: Read after write
        $display("Test 3: Read after write");
        test_read_after_write();

        // Test 4: All addresses
        $display("Test 4: All memory addresses");
        test_all_addresses();

        // Test 5: Consecutive writes
        $display("Test 5: Consecutive writes");
        test_consecutive_writes();
        check_memory();

        // Test 6: Repeated start
        $display("Test 6: Repeated start");
        test_repeated_start();

        // Test 7: Start/stop robustness
        $display("Test 7: Start/stop detection robustness");
        test_start_stop_robustness();

        // Test 8: Read with NACK
        $display("Test 8: Read with NACK");
        test_read_with_nack();

        // Test 9: Stop during transfer
        $display("Test 9: Stop during transfer");
        test_stop_during_transfer();

        // Test 10: Start during transfer
        $display("Test 10: Start during transfer");
        test_start_during_transfer();

        // Test 11: Address wrapping
        $display("Test 11: Address wrapping");
        test_address_wrapping();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
