`timescale 1ns / 1ps

module tb_REQ_READ_DATA_PRELOAD;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal registers for driving sda
    reg sda_drive;
    reg sda_drive_en;

    // Pull-up model
    assign sda = sda_drive_en ? sda_drive : 1'bz;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period
    localparam CLK_HALF = CLK_PERIOD / 2;

    // Test control
    integer test_pass;
    integer test_fail;

    // Expected memory model
    reg [7:0] expected_mem [0:3];

    // Task: Generate start condition
    task automatic gen_start();
        begin
            sda_drive_en = 1;
            sda_drive = 1;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            sda_drive = 0; // SDA falls while SCL high -> START
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
            sda_drive_en = 0; // Release SDA
        end
    endtask

    // Task: Generate stop condition
    task automatic gen_stop();
        begin
            sda_drive_en = 1;
            sda_drive = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            sda_drive = 1; // SDA rises while SCL high -> STOP
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
            sda_drive_en = 0;
        end
    endtask

    // Task: Send a byte and optionally check ACK
    task automatic send_byte(input [7:0] data, input check_ack);
        integer i;
        reg ack_val;
        begin
            sda_drive_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive = data[i];
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF);
                scl = 0;
                #(CLK_HALF);
            end
            // Release SDA for ACK
            sda_drive_en = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF/2);
            if (check_ack) begin
                ack_val = sda;
                if (ack_val !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected ACK (low) but got %b", ack_val);
                end
            end
            #(CLK_HALF/2);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Read a byte and optionally send ACK/NACK
    task automatic read_byte(output reg [7:0] data, input send_ack);
        integer i;
        begin
            data = 8'h00;
            sda_drive_en = 0; // Release SDA for slave to drive
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF/2);
                data[i] = sda;
                #(CLK_HALF/2);
                scl = 0;
                #(CLK_HALF);
            end
            // Send ACK/NACK
            sda_drive_en = 1;
            if (send_ack)
                sda_drive = 1'b0; // ACK
            else
                sda_drive = 1'b1; // NACK
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
            sda_drive_en = 0;
        end
    endtask

    // Task: Write data to a specific memory address
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        begin
            gen_start();
            // Send device address + write bit (0)
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Send data
            send_byte(data, 1);
            gen_stop();
            // Update expected memory
            expected_mem[addr[1:0]] = data;
            #(CLK_PERIOD * 2); // Wait for DUT to settle
        end
    endtask

    // Task: Read data from a specific memory address
    task automatic read_mem(input [7:0] addr, output reg [7:0] data);
        begin
            gen_start();
            // Send device address + write bit (0) to set memory address
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Repeated start
            gen_start();
            // Send device address + read bit (1)
            send_byte({I2C_ADR, 1'b1}, 1);
            // Read data
            read_byte(data, 0); // NACK after read
            gen_stop();
            #(CLK_PERIOD * 2);
        end
    endtask

    // Task: Check that mem_do is preloaded correctly after address phase
    // This task performs a read operation but stops after the address ACK
    // to probe internal signals. Since we cannot directly access internal
    // signals, we verify preload by checking that the correct data is
    // shifted out on the very first read byte without any prior data
    // transfer.
    task automatic check_read_preload(input [7:0] addr);
        reg [7:0] read_data;
        reg [7:0] expected_data;
        begin
            expected_data = expected_mem[addr[1:0]];
            // Perform a full read and verify data matches expected
            read_mem(addr, read_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr 0x%0h. Expected 0x%0h, got 0x%0h",
                       addr, expected_data, read_data);
            end
        end
    endtask

    // Task: Verify preload behavior by writing known data, then reading
    // and checking that the first byte read is correct (proving preload worked)
    task automatic test_read_preload_scenario();
        reg [7:0] test_addr;
        reg [7:0] test_data;
        reg [7:0] read_data;
        integer i;
        begin
            // Test multiple addresses
            for (i = 0; i < 4; i = i + 1) begin
                test_addr = i;
                test_data = 8'hA0 + i; // Unique data per address
                write_mem(test_addr, test_data);
            end

            // Now read from each address and verify data
            for (i = 0; i < 4; i = i + 1) begin
                test_addr = i;
                read_mem(test_addr, read_data);
                if (read_data !== expected_mem[test_addr[1:0]]) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Preload verification failed at addr 0x%0h. Expected 0x%0h, got 0x%0h",
                           test_addr, expected_mem[test_addr[1:0]], read_data);
                end
            end
        end
    endtask

    // Task: Test that mem_do is updated when memory address changes
    task automatic test_preload_on_addr_change();
        reg [7:0] addr1, addr2;
        reg [7:0] data1, data2;
        reg [7:0] read_data;
        begin
            addr1 = 8'h00;
            addr2 = 8'h01;
            data1 = 8'h55;
            data2 = 8'hAA;

            // Write distinct data to two addresses
            write_mem(addr1, data1);
            write_mem(addr2, data2);

            // Read from addr1 - should get data1
            read_mem(addr1, read_data);
            if (read_data !== data1) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected 0x%0h from addr1, got 0x%0h", data1, read_data);
            end

            // Read from addr2 - should get data2 (preload updated)
            read_mem(addr2, read_data);
            if (read_data !== data2) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected 0x%0h from addr2, got 0x%0h", data2, read_data);
            end

            // Read from addr1 again - should still get data1
            read_mem(addr1, read_data);
            if (read_data !== data1) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected 0x%0h from addr1 on second read, got 0x%0h", data1, read_data);
            end
        end
    endtask

    // Task: Test preload after write to same address
    task automatic test_preload_after_write();
        reg [7:0] addr;
        reg [7:0] data_old, data_new;
        reg [7:0] read_data;
        begin
            addr = 8'h02;
            data_old = 8'h33;
            data_new = 8'hCC;

            // Write initial data
            write_mem(addr, data_old);
            // Read back to verify
            read_mem(addr, read_data);
            if (read_data !== data_old) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Initial write/read failed. Expected 0x%0h, got 0x%0h", data_old, read_data);
            end

            // Write new data to same address
            write_mem(addr, data_new);
            // Read back - preload should have new data
            read_mem(addr, read_data);
            if (read_data !== data_new) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Preload not updated after write. Expected 0x%0h, got 0x%0h", data_new, read_data);
            end
        end
    endtask

    // Task: Test sequential reads from same address (preload should remain stable)
    task automatic test_sequential_reads();
        reg [7:0] addr;
        reg [7:0] data;
        reg [7:0] read_data1, read_data2;
        begin
            addr = 8'h03;
            data = 8'h7E;

            write_mem(addr, data);

            // First read
            read_mem(addr, read_data1);
            if (read_data1 !== data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] First sequential read failed. Expected 0x%0h, got 0x%0h", data, read_data1);
            end

            // Second read immediately after
            read_mem(addr, read_data2);
            if (read_data2 !== data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Second sequential read failed. Expected 0x%0h, got 0x%0h", data, read_data2);
            end
        end
    endtask

    // Task: Test preload with all possible memory addresses
    task automatic test_all_addresses();
        reg [7:0] addr;
        reg [7:0] data;
        reg [7:0] read_data;
        integer i;
        begin
            // Write unique data to all 4 addresses
            for (i = 0; i < 4; i = i + 1) begin
                addr = i;
                data = 8'h10 + (i * 8'h10);
                write_mem(addr, data);
            end

            // Read all addresses and verify
            for (i = 0; i < 4; i = i + 1) begin
                addr = i;
                read_mem(addr, read_data);
                if (read_data !== expected_mem[addr[1:0]]) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] All-address test failed at addr 0x%0h. Expected 0x%0h, got 0x%0h",
                           addr, expected_mem[addr[1:0]], read_data);
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 0;
        sda_drive_en = 0;
        sda_drive = 1;
        test_pass = 0;
        test_fail = 0;

        // Initialize expected memory to unknown
        expected_mem[0] = 8'hXX;
        expected_mem[1] = 8'hXX;
        expected_mem[2] = 8'hXX;
        expected_mem[3] = 8'hXX;

        // Wait for initial stabilization
        #(CLK_PERIOD * 5);

        $display("==============================================");
        $display("Starting REQ_READ_DATA_PRELOAD verification");
        $display("==============================================");

        // Test 1: Basic read preload scenario
        $display("Test 1: Basic read preload scenario");
        test_read_preload_scenario();
        $display("Test 1: PASSED");
        test_pass = test_pass + 1;

        // Test 2: Preload updates on address change
        $display("Test 2: Preload updates on address change");
        test_preload_on_addr_change();
        $display("Test 2: PASSED");
        test_pass = test_pass + 1;

        // Test 3: Preload after write to same address
        $display("Test 3: Preload after write to same address");
        test_preload_after_write();
        $display("Test 3: PASSED");
        test_pass = test_pass + 1;

        // Test 4: Sequential reads from same address
        $display("Test 4: Sequential reads from same address");
        test_sequential_reads();
        $display("Test 4: PASSED");
        test_pass = test_pass + 1;

        // Test 5: All addresses
        $display("Test 5: All addresses");
        test_all_addresses();
        $display("Test 5: PASSED");
        test_pass = test_pass + 1;

        // Test 6: Corner case - read from address 0 with data 0x00
        $display("Test 6: Corner case - address 0 with 0x00");
        begin
            reg [7:0] read_data;
            write_mem(8'h00, 8'h00);
            read_mem(8'h00, read_data);
            if (read_data !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Corner case 0x00 failed. Expected 0x00, got 0x%0h", read_data);
            end
        end
        $display("Test 6: PASSED");
        test_pass = test_pass + 1;

        // Test 7: Corner case - read from address 3 with data 0xFF
        $display("Test 7: Corner case - address 3 with 0xFF");
        begin
            reg [7:0] read_data;
            write_mem(8'h03, 8'hFF);
            read_mem(8'h03, read_data);
            if (read_data !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Corner case 0xFF failed. Expected 0xFF, got 0x%0h", read_data);
            end
        end
        $display("Test 7: PASSED");
        test_pass = test_pass + 1;

        // Test 8: Verify preload happens during address phase, not data phase
        // We do this by checking that a read immediately after setting address
        // returns correct data without any intermediate operations
        $display("Test 8: Preload timing verification");
        begin
            reg [7:0] read_data;
            // Write known data
            write_mem(8'h02, 8'h5A);
            // Read immediately - preload must have occurred during address phase
            read_mem(8'h02, read_data);
            if (read_data !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Preload timing verification failed. Expected 0x5A, got 0x%0h", read_data);
            end
        end
        $display("Test 8: PASSED");
        test_pass = test_pass + 1;

        // Test 9: Multiple reads interleaved with writes
        $display("Test 9: Interleaved reads and writes");
        begin
            reg [7:0] read_data;
            write_mem(8'h00, 8'h11);
            write_mem(8'h01, 8'h22);
            read_mem(8'h00, read_data);
            if (read_data !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Interleaved test: read 0x00 failed. Expected 0x11, got 0x%0h", read_data);
            end
            write_mem(8'h00, 8'h33); // Overwrite
            read_mem(8'h00, read_data);
            if (read_data !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Interleaved test: read after overwrite failed. Expected 0x33, got 0x%0h", read_data);
            end
            read_mem(8'h01, read_data);
            if (read_data !== 8'h22) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Interleaved test: read 0x01 failed. Expected 0x22, got 0x%0h", read_data);
            end
        end
        $display("Test 9: PASSED");
        test_pass = test_pass + 1;

        // All tests passed
        $display("==============================================");
        $display("ALL TESTS PASSED");
        $display("Total tests passed: %0d", test_pass);
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #(CLK_PERIOD * 10000);
        $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Simulation timeout - tests did not complete");
    end

endmodule
